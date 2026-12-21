<#
.SYNOPSIS
    Lists enabled Active Directory user accounts that have not logged on for N days.

.DESCRIPTION
    Read-only. Uses Search-ADAccount to find inactive accounts, then exports name,
    last logon, password age and location (OU) to CSV.
    LastLogonDate comes from lastLogonTimestamp, which replicates with a delay of up
    to 14 days by default: treat results as "inactive for at least N - 14 days".

    Requirements:
    ActiveDirectory module (RSAT). Any domain user can read these attributes.

.EXAMPLE
    .\Get-ClxInactiveAdUsers.ps1 -Days 90

.EXAMPLE
    .\Get-ClxInactiveAdUsers.ps1 -Days 180 -SearchBase "OU=Users,DC=cyberlabx,DC=lab" -OutFile C:\Reports\inactive.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    # ---- Adapt these values -------------------------------------------------
    [int]    $Days       = 90,                                  # inactivity threshold
    [string] $SearchBase = (Get-ADDomain).DistinguishedName,    # where to search
    [string] $OutFile    = "$env:TEMP\clx-inactive-users.csv"
    # -------------------------------------------------------------------------
)
Import-Module ActiveDirectory -ErrorAction Stop

$users = Search-ADAccount -AccountInactive -UsersOnly -TimeSpan (New-TimeSpan -Days $Days) -SearchBase $SearchBase |
    Where-Object Enabled |                                       # keep enabled accounts only
    Get-ADUser -Properties LastLogonDate, PasswordLastSet, WhenCreated, Description

$report = $users | ForEach-Object {
    [pscustomobject]@{
        SamAccountName  = $_.SamAccountName
        Name            = $_.Name
        LastLogonDate   = $_.LastLogonDate                       # empty = never logged on
        PasswordLastSet = $_.PasswordLastSet
        WhenCreated     = $_.WhenCreated
        Description     = $_.Description
        OU              = ($_.DistinguishedName -split ',', 2)[1]
    }
}

$report | Sort-Object LastLogonDate | Format-Table SamAccountName, LastLogonDate, PasswordLastSet, OU -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$($report.Count) inactive enabled account(s). Report: $OutFile"
