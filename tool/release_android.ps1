# Builds the signed app bundle for Google Play.
#
#   powershell -ExecutionPolicy Bypass -File tool\release_android.ps1
#
# The first run asks for the keystore password and saves it in
# android\key.properties, which git ignores. Later runs only build.
Set-Location (Join-Path $PSScriptRoot '..')

$keystore = 'android\upload-keystore.jks'
$properties = 'android\key.properties'
$bundle = 'build\app\outputs\bundle\release\app-release.aab'

if (-not (Test-Path $keystore)) {
    Write-Host "$keystore is missing. See docs\play-store-release.md." -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $properties)) {
    $secure = Read-Host 'Keystore password' -AsSecureString
    $password = (New-Object System.Net.NetworkCredential('', $secure)).Password
    $env:MBH_STORE_PASSWORD = $password
    $details = keytool -list -v -keystore $keystore -alias upload '-storepass:env' MBH_STORE_PASSWORD
    $worked = $LASTEXITCODE -eq 0
    Remove-Item Env:\MBH_STORE_PASSWORD
    if (-not $worked) {
        Write-Host 'That password did not open the keystore. Run this again.' -ForegroundColor Red
        exit 1
    }

    # Backslashes have a special meaning in a .properties file.
    $escaped = $password.Replace('\', '\\')
    $lines = "storePassword=$escaped", "keyPassword=$escaped", 'keyAlias=upload', 'storeFile=../upload-keystore.jks'
    [IO.File]::WriteAllLines((Join-Path (Get-Location) $properties), $lines)

    # The fingerprints are public. Firebase needs them for Google Sign-In.
    New-Item -ItemType Directory -Force build | Out-Null
    $details | Select-String 'SHA1:|SHA256:' | ForEach-Object { $_.Line.Trim() } |
        Set-Content -Encoding ascii 'build\upload-key-fingerprints.txt'
    Get-Content 'build\upload-key-fingerprints.txt'
}

# Never leave an older bundle behind that could be uploaded by mistake.
if (Test-Path $bundle) { Remove-Item $bundle }

flutter build appbundle --release
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $bundle)) {
    Write-Host 'The build did not finish. Copy the error above to get help.' -ForegroundColor Red
    exit 1
}
Write-Host "Ready: $bundle" -ForegroundColor Green
