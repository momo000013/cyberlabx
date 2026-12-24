<#
.SYNOPSIS
    Reports which computers in Active Directory are covered by Windows LAPS or legacy LAPS, and which passwords are overdue.

.DESCRIPTION
    Read-only. For every enabled computer account the script reads only the password expiration
    time, never the password itself:
    - msLAPS-PasswordExpirationTime: set by Windows LAPS.
    - ms-Mcs-AdmPwdExpirationTime: set by legacy Microsoft LAPS.
    Result per computer:
    - Windows LAPS: the Windows LAPS attribute has a value.
    - Legacy LAPS: only the legacy attribute has a value (migration still to do).
    - Both: both attributes have a value. Never manage the same account with both.
    - None: no value found. The device is not covered, or it has not written a password yet.
    - Overdue: the expiration time is more than -GraceDays in the past. The device may be offline,
      cannot reach a DC, or the policy is not applied.
    Domain controllers are left out by default, because they use the DSRM password instead.
    Computers that have not logged on for -InactiveDays are counted but not listed.
    If the account that runs the script cannot read the expiration attributes, covered computers
    show as None. Check a few by hand before you trust a long list of None.

    Requirements:
    ActiveDirectory module (RSAT). Windows LAPS schema extension for the Windows LAPS column
    (Update-LapsADSchema).

.EXAMPLE
    .\Get-ClxLapsReport.ps1
    Report for the whole domain, CSV in the temp folder.

.EXAMPLE
    .\Get-ClxLapsReport.ps1 -SearchBase "OU=Servers,DC=cyberlabx,DC=lab" -InactiveDays 30 -OutFile C:\Temp\laps.csv
    Only one OU, and only computers active in the last 30 days.

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $SearchBase,
    [int]    $InactiveDays = 60,
    [int]    $GraceDays = 2,
    [switch] $IncludeDomainControllers,
    [string] $OutFile = "$env:TEMP\clx-laps-report.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

# Which of the two attribute sets exist in the schema?
$schemaNc = (Get-ADRootDSE).schemaNamingContext
function Test-SchemaAttribute([string] $Name) {
    [bool](Get-ADObject -SearchBase $schemaNc -LDAPFilter "(lDAPDisplayName=$Name)" -ErrorAction SilentlyContinue)
}
$hasWin    = Test-SchemaAttribute 'msLAPS-PasswordExpirationTime'
$hasLegacy = Test-SchemaAttribute 'ms-Mcs-AdmPwdExpirationTime'
if (-not $hasWin)    { Write-Warning 'Windows LAPS schema not found (Update-LapsADSchema). The Windows LAPS column stays empty.' }
if (-not $hasLegacy) { Write-Verbose 'Legacy LAPS schema not found. That is fine on a domain that never used it.' }

$props = @('OperatingSystem', 'LastLogonDate', 'PrimaryGroupID')
if ($hasWin)    { $props += 'msLAPS-PasswordExpirationTime' }
if ($hasLegacy) { $props += 'ms-Mcs-AdmPwdExpirationTime' }

$q = @{ Filter = 'Enabled -eq $true'; Properties = $props }
if ($SearchBase) { $q.SearchBase = $SearchBase }

$now    = Get-Date
$cutoff = $now.AddDays(-$InactiveDays)
$skippedInactive = 0

function ConvertFrom-ClxFileTime($v) {
    # 0 or missing = no value. Large integers come back as Int64 FILETIME (UTC).
    if (-not $v -or [int64]$v -le 0) { return $null }
    [datetime]::FromFileTimeUtc([int64]$v).ToLocalTime()
}

$report = foreach ($c in Get-ADComputer @args2) {
    if (-not $IncludeDomainControllers -and $c.PrimaryGroupID -in 516, 521) { continue }
    if ($InactiveDays -gt 0 -and $c.LastLogonDate -and $c.LastLogonDate -lt $cutoff) { $skippedInactive++; continue }

    $win    = ConvertFrom-ClxFileTime $c.'msLAPS-PasswordExpirationTime'
    $legacy = ConvertFrom-ClxFileTime $c.'ms-Mcs-AdmPwdExpirationTime'

    if     ($win -and $legacy) { $kind = 'Both' }
    elseif ($win)              { $kind = 'Windows LAPS' }
    elseif ($legacy)           { $kind = 'Legacy LAPS' }
    else                       { $kind = 'None' }

    $exp = $win
    if (-not $exp) { $exp = $legacy }
    $overdue = $false
    if ($exp -and $exp -lt $now.AddDays(-$GraceDays)) { $overdue = $true }

    [pscustomobject]@{
        Computer         = $c.Name
        LAPS             = $kind
        PasswordExpires  = $exp
        Overdue          = $overdue
        OperatingSystem  = $c.OperatingSystem
        LastLogon        = $c.LastLogonDate
        OU               = ($c.DistinguishedName -split ',', 2)[1]
    }
}

$report = @($report)
if (-not $report) { Write-Host 'No computer found.' -ForegroundColor Yellow; return }

Write-Host ''
$report | Group-Object LAPS | Sort-Object Name | Select-Object @{n='LAPS';e={$_.Name}}, Count | Format-Table -AutoSize
$overdueCount = @($report | Where-Object Overdue).Count
Write-Host "Computers listed: $($report.Count). Overdue (more than $GraceDays days): $overdueCount. Skipped as inactive ($InactiveDays days): $skippedInactive."

$report | Sort-Object LAPS, Computer | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Start with None and Overdue. Report: $OutFile"
