<#
.SYNOPSIS
    Flags risky settings on enabled AD user accounts.

.DESCRIPTION
    Read-only. Reports enabled users with:
      - PasswordNeverExpires
      - PasswordNotRequired (account may have an empty password)
      - Kerberos pre-authentication disabled (AS-REP roastable)
      - a servicePrincipalName (Kerberoastable user account)
      - AdminCount = 1 (is or was in a privileged group)

    Requirements:
    ActiveDirectory module (RSAT).

.EXAMPLE
    .\Get-ClxAdAccountHygiene.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $OutFile = "$env:TEMP\clx-ad-hygiene.csv"
)
Import-Module ActiveDirectory -ErrorAction Stop

$props = 'PasswordNeverExpires', 'PasswordNotRequired', 'DoesNotRequirePreAuth',
         'ServicePrincipalName', 'AdminCount', 'PasswordLastSet', 'LastLogonDate'

$report = Get-ADUser -Filter 'Enabled -eq $true' -Properties $props | ForEach-Object {
    $flags = @()
    if ($_.PasswordNeverExpires)  { $flags += 'PasswordNeverExpires' }
    if ($_.PasswordNotRequired)   { $flags += 'PasswordNotRequired' }
    if ($_.DoesNotRequirePreAuth) { $flags += 'NoKerberosPreAuth' }
    if ($_.ServicePrincipalName -and $_.SamAccountName -ne 'krbtgt') { $flags += 'HasSPN' }
    if ($_.AdminCount -eq 1)      { $flags += 'AdminCount' }
    if ($flags) {
        [pscustomobject]@{
            SamAccountName  = $_.SamAccountName
            Flags           = $flags -join ', '
            PasswordLastSet = $_.PasswordLastSet
            LastLogonDate   = $_.LastLogonDate
        }
    }
}

$report | Sort-Object Flags | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$($report.Count) account(s) flagged. Report: $OutFile"
