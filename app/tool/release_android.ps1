# Builds the Android App Bundle for Google Play. Run from the app folder:
#     powershell -ExecutionPolicy Bypass -File tool\release_android.ps1 [-SkipTests]
#
# Needs the upload key (tool\make_upload_key.ps1, once). Every upload to Play needs a higher build
# number: raise the number after '+' in pubspec.yaml's version (2.0.0+1 -> 2.0.0+2) before building.
#
# Creates build\release\Phoebix-<version>-android\Phoebix-<version>+<build>.aab and SHA256SUMS.txt.
param([switch]$SkipTests)
$ErrorActionPreference = 'Stop'
$app = Split-Path -Parent $PSScriptRoot
Set-Location $app

function Fail($message) { Write-Host "Error: $message" -ForegroundColor Red; exit 1 }

$full = ((Get-Content pubspec.yaml | Where-Object { $_ -match '^version:' }) -replace '^version:\s*', '').Trim()
$version = $full.Split('+')[0]
if (-not $full.Contains('+')) { Fail "pubspec.yaml's version needs a build number, e.g. $version+1." }

$keyFile = 'android\key.properties'
if (-not (Test-Path $keyFile)) { Fail 'no upload key. Run tool\make_upload_key.ps1 first.' }
$store = ((Get-Content $keyFile | Where-Object { $_ -match '^storeFile=' }) -replace '^storeFile=', '').Trim()
if (-not (Test-Path $store)) { Fail "the upload keystore $store named in $keyFile is missing." }

if (-not $SkipTests) {
    Write-Host 'Running the tests...'
    flutter test
    if ($LASTEXITCODE -ne 0) { Fail 'the tests failed.' }
    # The shared packages the app is built from have their own tests (plain Dart).
    foreach ($package in 'phoebix_core', 'phoebix_sync_protocol') {
        Push-Location "..\packages\$package"
        dart test
        $packageTests = $LASTEXITCODE
        Pop-Location
        if ($packageTests -ne 0) { Fail "the $package tests failed." }
    }
}

Write-Host "Building Phoebix $full for Android..."
flutter build appbundle --release
if ($LASTEXITCODE -ne 0) { Fail 'flutter build appbundle failed.' }

$out = Join-Path $app "build\release\Phoebix-$version-android"
New-Item -ItemType Directory $out -Force | Out-Null
$aab = Join-Path $out "Phoebix-$full.aab"
Copy-Item 'build\app\outputs\bundle\release\app-release.aab' $aab -Force
"$((Get-FileHash $aab -Algorithm SHA256).Hash.ToLower())  $(Split-Path -Leaf $aab)" |
    Set-Content (Join-Path $out 'SHA256SUMS.txt') -Encoding ascii

Write-Host ''
Write-Host "Done: $aab" -ForegroundColor Green
Write-Host 'Upload it in Play Console -> Test and release -> Internal testing -> Create new release.'
