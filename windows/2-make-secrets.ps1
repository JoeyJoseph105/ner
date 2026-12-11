# Step 2 (Windows PowerShell): turn the Apple certificate + profiles into GitHub secrets.
# Run after step 1, once you have saved:
#   keys\distribution.cer          (from Apple)
#   keys\Ner_AdHoc.mobileprovision        (profile named "Ner AdHoc")
#   keys\Ner_Widgets_AdHoc.mobileprovision (profile named "Ner Widgets AdHoc")
#
# Run:  powershell -ExecutionPolicy Bypass -File .\2-make-secrets.ps1
# It writes keys\secrets.txt. Paste each value into GitHub -> Settings -> Secrets and variables -> Actions.
# Delete secrets.txt afterwards. Never commit the keys folder (the .gitignore already excludes it).

function Find-OpenSSL {
  $cmd = Get-Command openssl -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  foreach ($p in @("C:\Program Files\Git\usr\bin\openssl.exe", "C:\Program Files\OpenSSL-Win64\bin\openssl.exe")) {
    if (Test-Path $p) { return $p }
  }
  throw "OpenSSL not found."
}

$openssl = Find-OpenSSL
$keys = Join-Path $PSScriptRoot "keys"

$secure = Read-Host "Choose a password for the .p12 file" -AsSecureString
$pw = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
$team = Read-Host "Apple Team ID (10 characters, developer.apple.com -> Membership details)"

& $openssl x509 -inform DER -in "$keys\distribution.cer" -out "$keys\distribution.pem"
# SHA1/3DES settings so macOS 'security import' accepts a file made by OpenSSL 3.
& $openssl pkcs12 -export -inkey "$keys\ner.key" -in "$keys\distribution.pem" -out "$keys\ner.p12" `
  -password "pass:$pw" -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1

function B64($path) { [Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) }

@"
BUILD_CERT_P12_BASE64:
$(B64 "$keys\ner.p12")

BUILD_CERT_PASSWORD:
$pw

PROFILE_APP_BASE64:
$(B64 "$keys\Ner_AdHoc.mobileprovision")

PROFILE_WIDGET_BASE64:
$(B64 "$keys\Ner_Widgets_AdHoc.mobileprovision")

TEAM_ID:
$team
"@ | Set-Content -Encoding ASCII "$keys\secrets.txt"

Write-Host "Wrote $keys\secrets.txt  (five secrets). Paste into GitHub, then delete the file."
