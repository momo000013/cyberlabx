<#
.SYNOPSIS
    Shows the real last logon, bad password count and lockout state of a user, DC by DC.

.DESCRIPTION
    Read-only. Some attributes are not replicated between domain controllers:
    lastLogon, badPwdCount and badPasswordTime are kept per DC. lastLogonTimestamp is
    replicated but can lag by up to about 14 days. To answer "when did this person really log on"
    or "where is the account getting locked", you have to ask every DC. This script does that.

    The DC that shows the latest badPasswordTime is usually the one closest to the device that
    sends the bad password. Look at event 4740 (lockout) and 4771/4776 (failed auth) on that DC
    and on the PDC emulator to find the source computer.

    Requirements:
    ActiveDirectory module (RSAT). Every DC must be reachable on TCP 9389 (AD Web Services).

.EXAMPLE
    .\Get-ClxAdUserLogonInfo.ps1 -Identity clx.admin

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Identity,
    [string] $OutFile = "$env:TEMP\clx-ad-user-logon.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

function ConvertFrom-FileTime($v) {
    if ($v -and [int64]$v -gt 0) { [datetime]::FromFileTime([int64]$v) } else { $null }
}

$pdc  = (Get-ADDomain).PDCEmulator
$base = Get-ADUser $Identity -Server $pdc -Properties lastLogonTimestamp, LockedOut, lockoutTime, PasswordLastSet, PasswordExpired, Enabled

Write-Host "`n$($base.SamAccountName)  enabled=$($base.Enabled)  lockedOut=$($base.LockedOut)  passwordLastSet=$($base.PasswordLastSet)  passwordExpired=$($base.PasswordExpired)"
Write-Host "lastLogonTimestamp (replicated, can lag ~14 days): $(ConvertFrom-FileTime $base.lastLogonTimestamp)"

$report = foreach ($dc in Get-ADDomainController -Filter *) {
    try {
        $u = Get-ADUser $base.DistinguishedName -Server $dc.HostName -Properties lastLogon, badPwdCount, badPasswordTime, lockoutTime -ErrorAction Stop
        [pscustomobject]@{
            DC              = $dc.HostName
            Site            = $dc.Site
            LastLogon       = ConvertFrom-FileTime $u.lastLogon
            BadPwdCount     = $u.badPwdCount
            BadPasswordTime = ConvertFrom-FileTime $u.badPasswordTime
            LockoutTime     = ConvertFrom-FileTime $u.lockoutTime
        }
    } catch {
        [pscustomobject]@{ DC = $dc.HostName; Site = $dc.Site; LastLogon = 'UNREACHABLE'; BadPwdCount = $null; BadPasswordTime = $null; LockoutTime = $null }
    }
}

$report | Sort-Object BadPasswordTime -Descending | Format-Table -AutoSize
$real = $report | Where-Object { $_.LastLogon -is [datetime] } | Sort-Object LastLogon -Descending | Select-Object -First 1
if ($real) { Write-Host "Most recent logon: $($real.LastLogon) on $($real.DC)" -ForegroundColor Green }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
