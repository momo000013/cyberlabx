<#
.SYNOPSIS
    Signs .rdp files with rdpsign.exe so users no longer get the "unknown publisher" warning.

.DESCRIPTION
    Changes the .rdp files you point to. Supports -WhatIf.
    A signed .rdp file shows the publisher name to the user and cannot be changed without
    breaking the signature, which protects against tampered connection files (a known phishing
    trick that redirects drives and clipboard to an attacker's server).
    The script:
    - cleans the thumbprint you paste (spaces and the invisible characters the certificate
      dialog adds are removed)
    - checks the certificate exists in LocalMachine\My or CurrentUser\My with its private key
    - calls %windir%\System32\rdpsign.exe /sha256 <thumbprint> <file> (Sysnative from a
      32-bit shell)
    - verifies that the file now contains signature:s: and signscope:s: lines
    Users must trust the issuing CA, and the certificate must be valid for Server Authentication
    or have the RDP signing purpose your PKI uses.

    Requirements:
    Windows with rdpsign.exe (Windows 10 / Server 2016 and later). The certificate with its private key.

.EXAMPLE
    .\Set-ClxRdpFileSignature.ps1 -Path .\CLX-RDS.rdp -Thumbprint "01 23 45 67 89 ab cd ef 01 23 45 67 89 ab cd ef 01 23 45 67"

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string[]] $Path,
    [Parameter(Mandatory)] [string]   $Thumbprint
)

# Remove spaces, invisible direction marks and anything that is not hex
$tp = ($Thumbprint -replace '[^0-9a-fA-F]', '').ToUpper()
if ($tp.Length -ne 40) { throw "The thumbprint must be 40 hex characters (SHA-1). Got $($tp.Length)." }

$cert = Get-ChildItem Cert:\LocalMachine\My, Cert:\CurrentUser\My -ErrorAction SilentlyContinue | Where-Object Thumbprint -eq $tp | Select-Object -First 1
if (-not $cert)               { throw "Certificate $tp not found in LocalMachine\My or CurrentUser\My." }
if (-not $cert.HasPrivateKey) { throw "Certificate $tp has no private key on this machine." }
if ($cert.NotAfter -lt (Get-Date)) { throw "Certificate $tp expired on $($cert.NotAfter)." }

$sys = if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) { 'Sysnative' } else { 'System32' }
$exe = Join-Path $env:windir "$sys\rdpsign.exe"
if (-not (Test-Path $exe)) { throw "rdpsign.exe not found at $exe." }

foreach ($p in $Path) {
    $f = Get-Item -LiteralPath $p -ErrorAction Stop
    if (-not $PSCmdlet.ShouldProcess($f.FullName, "Sign with $($cert.Subject)")) { continue }
    & $exe /sha256 $tp $f.FullName | Out-Null
    $txt = Get-Content -LiteralPath $f.FullName -Raw
    if ($LASTEXITCODE -eq 0 -and $txt -match 'signature:s:' -and $txt -match 'signscope:s:') {
        Write-Host "Signed: $($f.Name)" -ForegroundColor Green
    } else {
        Write-Host "Failed: $($f.Name) (rdpsign exit code $LASTEXITCODE)" -ForegroundColor Red
    }
}
