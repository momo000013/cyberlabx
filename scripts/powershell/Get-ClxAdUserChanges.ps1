<#
.SYNOPSIS
    Lists user accounts created or changed in the last N days, plus accounts that expire soon or are locked out.

.DESCRIPTION
    Read-only. Useful for a weekly review ("who was created this week?"), for a quick check after
    an incident, or to warn managers before contractor accounts expire.
    - Created   : whenCreated in the last -Days days
    - Changed   : whenChanged in the last -Days days (any attribute, including a logon timestamp
                  update, so expect noise: use it to narrow down, then check the details)
    - Expiring  : accountExpires within the next -ExpiringInDays days
    - LockedOut : accounts locked right now

    whenChanged is not replicated: each DC keeps its own value. The script queries the PDC emulator.

    Requirements:
    ActiveDirectory module (RSAT).

.EXAMPLE
    .\Get-ClxAdUserChanges.ps1 -Days 7

.EXAMPLE
    .\Get-ClxAdUserChanges.ps1 -Days 1 -SearchBase "OU=Users,OU=CLX,DC=cyberlabx,DC=lab"

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [int]    $Days           = 7,
    [int]    $ExpiringInDays = 30,
    [string] $SearchBase,
    [string] $OutFile        = "$env:TEMP\clx-ad-user-changes.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

$pdc   = (Get-ADDomain).PDCEmulator
$since = (Get-Date).AddDays(-$Days)
$until = (Get-Date).AddDays($ExpiringInDays)
$p     = @{ Server = $pdc; Properties = 'whenCreated', 'whenChanged', 'AccountExpirationDate', 'LockedOut', 'Enabled', 'Description' }
if ($SearchBase) { $p.SearchBase = $SearchBase }

function Out-Row($u, $reason) {
    [pscustomobject]@{
        Reason         = $reason
        SamAccountName = $u.SamAccountName
        Name           = $u.Name
        Enabled        = $u.Enabled
        Created        = $u.whenCreated
        Changed        = $u.whenChanged
        Expires        = $u.AccountExpirationDate
        Description    = $u.Description
        DN             = $u.DistinguishedName
    }
}

$report = @()
$report += Get-ADUser @p -Filter { whenCreated -ge $since } | ForEach-Object { Out-Row $_ 'Created' }
$report += Get-ADUser @p -Filter { whenChanged -ge $since -and whenCreated -lt $since } | ForEach-Object { Out-Row $_ 'Changed' }
$report += Get-ADUser @p -Filter { AccountExpirationDate -ge $since -and AccountExpirationDate -le $until } |
           ForEach-Object { Out-Row $_ 'Expiring' }
$report += Search-ADAccount -LockedOut -UsersOnly -Server $pdc | Get-ADUser -Server $pdc -Properties $p.Properties |
           ForEach-Object { Out-Row $_ 'LockedOut' }

if (-not $report) { Write-Host "Nothing to report."; return }
$report | Group-Object Reason | ForEach-Object { Write-Host ("{0,-10} {1}" -f $_.Name, $_.Count) }
$report | Sort-Object Reason, Name | Format-Table Reason, SamAccountName, Name, Created, Changed, Expires -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
