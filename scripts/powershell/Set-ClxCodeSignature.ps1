<#
.SYNOPSIS
    Signs PowerShell scripts with a code-signing certificate and a timestamp, then checks the signature.

.DESCRIPTION
    Changes the files you point to (it appends a signature block). Supports -WhatIf.
    With an AllSigned or RemoteSigned execution policy, or with AppLocker / WDAC script rules,
    scripts must carry a valid signature. This script:
    - picks the code-signing certificate from Cert:\CurrentUser\My (or the one given by -Thumbprint)
      and refuses expired certificates or certificates without a private key
    - signs every .ps1 / .psm1 / .psd1 under -Path with SHA256 and a timestamp server.
      The timestamp keeps the signature valid after the certificate expires.
    - prints the result of Get-AuthenticodeSignature for each file
    A signed script must be signed again after every edit: any change breaks the signature.

    Requirements:
    A code-signing certificate with its private key (internal PKI or public CA).
    Internet or proxy access to the timestamp server.

.EXAMPLE
    .\Set-ClxCodeSignature.ps1 -Path C:\Scripts -WhatIf

.EXAMPLE
    .\Set-ClxCodeSignature.ps1 -Path .\Get-ClxDiskSpace.ps1 -Thumbprint 0123456789ABCDEF0123456789ABCDEF01234567

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $Path,
    [string] $Thumbprint,
    [string] $TimestampServer = 'http://timestamp.digicert.com',
    [switch] $Recurse
)

$certs = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert |
    Where-Object { $_.HasPrivateKey -and $_.NotAfter -gt (Get-Date) }
if ($Thumbprint) {
    $tp = ($Thumbprint -replace '[^0-9a-fA-F]', '').ToUpper()
    $certs = $certs | Where-Object Thumbprint -eq $tp
}
$cert = $certs | Sort-Object NotAfter -Descending | Select-Object -First 1
if (-not $cert) { throw "No valid code-signing certificate with a private key in Cert:\CurrentUser\My." }
Write-Host "Certificate: $($cert.Subject)  expires $($cert.NotAfter)  thumbprint $($cert.Thumbprint)"

$files = Get-ChildItem -Path $Path -File -Recurse:$Recurse -Include *.ps1, *.psm1, *.psd1
if ((Get-Item $Path) -is [IO.FileInfo]) { $files = Get-Item $Path }

foreach ($f in $files) {
    if ($PSCmdlet.ShouldProcess($f.FullName, 'Sign')) {
        $r = Set-AuthenticodeSignature -FilePath $f.FullName -Certificate $cert -HashAlgorithm SHA256 -TimestampServer $TimestampServer
        $c = if ($r.Status -eq 'Valid') { 'Green' } else { 'Yellow' }
        Write-Host ("{0,-10} {1}  {2}" -f $r.Status, $f.Name, $r.StatusMessage) -ForegroundColor $c
    }
}
