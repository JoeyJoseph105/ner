# Step 1 (Windows PowerShell): create a private key + certificate request (CSR) for Apple.
# Needs OpenSSL. Git for Windows includes it ("C:\Program Files\Git\usr\bin\openssl.exe"),
# or install with:  winget install ShiningLight.OpenSSL.Light
#
# Run:  powershell -ExecutionPolicy Bypass -File .\1-make-key-and-csr.ps1
# Keep ner.key private. Back it up: if you lose it you must create a new certificate.

param(
  [string]$Email = (Read-Host "Apple ID email"),
  [string]$Name  = (Read-Host "Your name")
)

function Find-OpenSSL {
  $cmd = Get-Command openssl -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  foreach ($p in @("C:\Program Files\Git\usr\bin\openssl.exe", "C:\Program Files\OpenSSL-Win64\bin\openssl.exe")) {
    if (Test-Path $p) { return $p }
  }
  throw "OpenSSL not found. Install Git for Windows or run: winget install ShiningLight.OpenSSL.Light"
}

$openssl = Find-OpenSSL
$out = Join-Path $PSScriptRoot "keys"
New-Item -ItemType Directory -Force -Path $out | Out-Null

& $openssl genrsa -out "$out\ner.key" 2048
& $openssl req -new -key "$out\ner.key" -out "$out\ner.csr" -subj "/emailAddress=$Email/CN=$Name/C=GB"

Write-Host ""
Write-Host "Done. Upload this file at developer.apple.com -> Certificates -> + -> Apple Distribution:"
Write-Host "  $out\ner.csr"
Write-Host "Download the .cer Apple gives you and save it as:  $out\distribution.cer"
