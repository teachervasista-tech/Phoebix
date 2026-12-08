# Builds the Windows release of Phoebix. Run from the app folder:
#     powershell -ExecutionPolicy Bypass -File tool\release_windows.ps1 [-SkipTests]
#
# Creates build\release\Phoebix-<version>\ with
#   Phoebix-Setup-<version>.exe       installer (shortcuts, upgrade, uninstall), for download or USB
#   Phoebix-<version>-portable.zip    the program folder, no installation needed
#   README.txt                        getting started for the pharmacy
#   SHA256SUMS.txt                    checksums to publish next to the downloads
param([switch]$SkipTests)
$ErrorActionPreference = 'Stop'
$app = Split-Path -Parent $PSScriptRoot
Set-Location $app

function Fail($message) { Write-Host "Error: $message" -ForegroundColor Red; exit 1 }

$version = ((Get-Content pubspec.yaml | Where-Object { $_ -match '^version:' }) -replace '^version:\s*', '').Split('+')[0].Trim()
if (-not $version) { Fail 'could not read the version from pubspec.yaml.' }

# Refuse to build a release nobody could activate.
$config = Get-Content lib\services\license_config.dart -Raw
if ($config -notmatch "keygenAccountId = '[0-9a-f-]{36}'" -or $config -notmatch "keygenPublicKeyHex = '[0-9a-f]{64}'") {
    Fail 'Keygen licensing is not configured in lib\services\license_config.dart.'
}

$iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe", "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { Fail 'Inno Setup 6 is not installed. Install it with: winget install --id JRSoftware.InnoSetup -e --scope user' }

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

Write-Host "Building Phoebix $version for Windows..."
flutter build windows --release
if ($LASTEXITCODE -ne 0) { Fail 'flutter build windows failed.' }

# The program folder, plus the Visual C++ runtime so it runs on a PC without it installed.
$stage = Join-Path $app 'build\release\stage'
if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
Copy-Item -Recurse 'build\windows\x64\runner\Release' $stage
$crt = Get-ChildItem 'C:\Program Files\Microsoft Visual Studio\*\*\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT' -Directory `
    -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
foreach ($dll in 'msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll') {
    $from = if ($crt -and (Test-Path (Join-Path $crt.FullName $dll))) { Join-Path $crt.FullName $dll } else { "$env:windir\System32\$dll" }
    if (-not (Test-Path $from)) { Fail "the Visual C++ runtime file $dll was not found." }
    Copy-Item $from $stage
}

$out = Join-Path $app "build\release\Phoebix-$version"
if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory $out | Out-Null

Write-Host 'Building the installer...'
& $iscc /Q "/DAppVersion=$version" "/DSourceDir=$stage" "/DOutDir=$out" 'installer\phoebix.iss'
if ($LASTEXITCODE -ne 0) { Fail 'the installer could not be built.' }

Write-Host 'Building the portable zip...'
Copy-Item 'installer\README-client.txt' (Join-Path $stage 'README.txt')
Compress-Archive -Path "$stage\*" -DestinationPath (Join-Path $out "Phoebix-$version-portable.zip") -Force
Copy-Item 'installer\README-client.txt' (Join-Path $out 'README.txt')

Get-ChildItem $out -File | Where-Object Name -ne 'SHA256SUMS.txt' | ForEach-Object {
    "$((Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower())  $($_.Name)"
} | Set-Content (Join-Path $out 'SHA256SUMS.txt') -Encoding ascii

Write-Host ''
Write-Host "Done: $out" -ForegroundColor Green
Get-ChildItem $out | ForEach-Object { '  {0,-40} {1,10:N0} bytes' -f $_.Name, $_.Length }
