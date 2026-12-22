<#
.SYNOPSIS
    Checks the TLS certificate that a server presents on the network: expiry, names and chain errors.

.DESCRIPTION
    Read-only. Opens a TLS connection to each target (host or host:port, default port 443),
    reads the certificate and reports the days left and any validation error.
    Complements Get-ClxExpiringCertificates, which reads the Windows certificate store.
    For services that start TLS directly (HTTPS, LDAPS 636, SMTPS 465), not STARTTLS.
    Exit code: 0 all OK, 1 at least one WARN, 2 at least one FAIL.

    Requirements:
    Windows PowerShell 5.1 and network access to the targets.

.EXAMPLE
    .\Test-ClxTlsCertificate.ps1 -Target mail.cyberlabx.lab, CLX-DC01.cyberlabx.lab:636 -WarnDays 30

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)] [string[]] $Target,
    [int]    $WarnDays = 30,
    [int]    $TimeoutMs = 5000,
    [string] $OutFile = "$env:TEMP\clx-tls-certificates.csv"
)

$results = foreach ($t in $Target) {
    $name, $port = $t -split ':', 2
    if (-not $port) { $port = 443 }
    $client = New-Object System.Net.Sockets.TcpClient
    $state = @{ Errors = '' }
    try {
        if (-not $client.ConnectAsync($name, [int]$port).Wait($TimeoutMs)) { throw 'Connection timed out' }
        # Accept the certificate so it can be read, but remember what validation found
        $check = [System.Net.Security.RemoteCertificateValidationCallback] { param($s, $c, $chain, $err) $state.Errors = "$err"; $true }
        $ssl = New-Object System.Net.Security.SslStream($client.GetStream(), $false, $check)
        $ssl.AuthenticateAsClient($name)
        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($ssl.RemoteCertificate)
        $days = [int][math]::Floor(($cert.NotAfter - (Get-Date)).TotalDays)
        $level = if ($days -lt 0 -or ($state.Errors -and $state.Errors -ne 'None')) { 'FAIL' } elseif ($days -le $WarnDays) { 'WARN' } else { 'OK' }
        [pscustomobject]@{ Level = $level; Target = $t; DaysLeft = $days; NotAfter = $cert.NotAfter; Subject = $cert.Subject; Issuer = $cert.Issuer; Errors = $state.Errors }
        $ssl.Dispose()
    }
    catch {
        [pscustomobject]@{ Level = 'FAIL'; Target = $t; DaysLeft = $null; NotAfter = $null; Subject = ''; Issuer = ''; Errors = $_.Exception.Message }
    }
    finally { $client.Close() }
}

$results | Format-Table Level, Target, DaysLeft, NotAfter, Errors -AutoSize
$results | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
if ($results | Where-Object Level -eq 'FAIL') { exit 2 }
if ($results | Where-Object Level -eq 'WARN') { exit 1 }
exit 0
