# Makes the Google Play upload key for Phoebix, once. Run from the app folder:
#     powershell -ExecutionPolicy Bypass -File tool\make_upload_key.ps1
#
# It creates a keystore OUTSIDE the project (default: %USERPROFILE%\phoebix-upload.jks) and writes
# android\key.properties pointing at it. Neither file is committed (android\.gitignore).
#
# Back up BOTH the .jks file and its password somewhere safe (a password manager). With Play App
# Signing, Google holds the real app-signing key; if this upload key is ever lost, the account owner
# can ask Google to reset it, but that takes days.
param(
    [string]$Keystore = (Join-Path $env:USERPROFILE 'phoebix-upload.jks'),
    [string]$Alias = 'upload'
)
$ErrorActionPreference = 'Stop'
$app = Split-Path -Parent $PSScriptRoot
$properties = Join-Path $app 'android\key.properties'

$keytool = @(
    (Get-Command keytool -ErrorAction SilentlyContinue).Source,
    'C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe',
    (Join-Path $env:JAVA_HOME 'bin\keytool.exe')
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $keytool) { throw 'keytool was not found. Install Android Studio (it includes Java) and try again.' }

if (Test-Path $Keystore) { throw "$Keystore already exists. Use it, or pass -Keystore with a new path." }

$first = Read-Host 'Choose a password for the upload key (at least 8 characters)' -AsSecureString
$again = Read-Host 'Type it again' -AsSecureString
$plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($first))
$check = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($again))
if ($plain -ne $check) { throw 'The two passwords differ. Nothing was created.' }
if ($plain.Length -lt 8) { throw 'The password is too short. Nothing was created.' }

$owner = Read-Host 'Business or developer name for the key (e.g. Phoebix)'
if (-not $owner) { $owner = 'Phoebix' }

& $keytool -genkeypair -v -keystore $Keystore -storetype JKS -alias $Alias -keyalg RSA -keysize 2048 `
    -validity 10000 -storepass $plain -keypass $plain -dname "CN=$owner, O=$owner, C=IN"
if ($LASTEXITCODE -ne 0) { throw 'keytool could not create the key.' }

$store = $Keystore -replace '\\', '/'
@"
storeFile=$store
storePassword=$plain
keyAlias=$Alias
keyPassword=$plain
"@ | Set-Content -Path $properties -Encoding ascii

Write-Host ''
Write-Host "Upload key created: $Keystore"
Write-Host "Gradle reads it through: $properties"
Write-Host 'Back up the .jks file and the password now. Then build with tool\release_android.ps1.'
