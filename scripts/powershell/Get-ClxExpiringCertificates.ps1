<#
.SYNOPSIS
    Lists certificates in the computer store that expire within N days (or already expired).

.DESCRIPTION
    Read-only. Checks Cert:\LocalMachine\My on each computer through PowerShell remoting.
    Shows subject, issuer, expiry date, days left, thumbprint and whether a private key exists.

    Requirements:
    Windows PowerShell 5.1. WinRM enabled on remote targets, admin rights on them.

.EXAMPLE
    .\Get-ClxExpiringCertificates.ps1 -Days 60

.EXAMPLE
    .\Get-ClxExpiringCertificates.ps1 -ComputerName CLX-EX01, CLX-WEB01 -Days 30 -IncludeExpired

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [int]      $Days         = 60,
    [switch]   $IncludeExpired,
    [string]   $OutFile      = "$env:TEMP\clx-expiring-certs.csv"
)

$scriptBlock = {
    param($Days, $IncludeExpired)
    $now = Get-Date
    Get-ChildItem Cert:\LocalMachine\My | Where-Object {
        $_.NotAfter -le $now.AddDays($Days) -and ($IncludeExpired -or $_.NotAfter -ge $now)
    } | ForEach-Object {
        [pscustomobject]@{
            Subject       = $_.Subject
            Issuer        = $_.Issuer
            NotAfter      = $_.NotAfter
            DaysLeft      = [int]($_.NotAfter - $now).TotalDays    # negative = expired
            HasPrivateKey = $_.HasPrivateKey
            Thumbprint    = $_.Thumbprint
        }
    }
}

$report = Invoke-Command -ComputerName $ComputerName -ScriptBlock $scriptBlock -ArgumentList $Days, $IncludeExpired.IsPresent |
    Select-Object @{n='Computer';e={$_.PSComputerName}}, Subject, DaysLeft, NotAfter, HasPrivateKey, Issuer, Thumbprint

$report | Sort-Object DaysLeft | Format-Table Computer, DaysLeft, NotAfter, Subject -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
