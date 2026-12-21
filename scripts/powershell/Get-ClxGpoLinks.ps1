<#
.SYNOPSIS
    Lists every GPO with where it is linked, whether the link is enabled or enforced, and flags GPOs that are linked nowhere or fully disabled.

.DESCRIPTION
    Read-only. Over the years GPOs pile up. This report answers:
    - which OUs, domains and sites each GPO is linked to
    - links that are disabled, and links that are enforced
    - GPOs linked nowhere (candidates for clean-up, after a backup)
    - GPOs with both user and computer settings disabled
    - GPOs whose user and computer versions differ between AD and SYSVOL (replication issue)

    The link information comes from Get-GPOReport (XML), one call per GPO, so it can take a
    minute in a large domain.

    Requirements:
    GroupPolicy module (RSAT Group Policy Management).

.EXAMPLE
    .\Get-ClxGpoLinks.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $OutFile = "$env:TEMP\clx-gpo-links.csv"
)

Import-Module GroupPolicy -ErrorAction Stop

$report = foreach ($gpo in Get-GPO -All | Sort-Object DisplayName) {
    [xml]$x = Get-GPOReport -Guid $gpo.Id -ReportType Xml
    $links  = @($x.GPO.LinksTo)
    $verMismatch = ($gpo.User.DSVersion -ne $gpo.User.SysvolVersion) -or ($gpo.Computer.DSVersion -ne $gpo.Computer.SysvolVersion)

    if (-not $links -or -not $links[0]) {
        [pscustomobject]@{ GPO = $gpo.DisplayName; Status = $gpo.GpoStatus; LinkedTo = '(not linked)'; LinkEnabled = $null
                           Enforced = $null; VersionMismatch = $verMismatch; Modified = $gpo.ModificationTime }
        continue
    }
    foreach ($l in $links) {
        [pscustomobject]@{
            GPO             = $gpo.DisplayName
            Status          = $gpo.GpoStatus
            LinkedTo        = $l.SOMPath
            LinkEnabled     = $l.Enabled
            Enforced        = $l.NoOverride
            VersionMismatch = $verMismatch
            Modified        = $gpo.ModificationTime
        }
    }
}

$report | Format-Table GPO, LinkedTo, LinkEnabled, Enforced, Status -AutoSize
$u = @($report | Where-Object LinkedTo -eq '(not linked)')
$d = @($report | Where-Object Status -eq 'AllSettingsDisabled' | Select-Object -Unique GPO)
$m = @($report | Where-Object VersionMismatch | Select-Object -Unique GPO)
Write-Host "Not linked: $($u.Count)   All settings disabled: $($d.Count)   AD/SYSVOL version mismatch: $($m.Count)"
Write-Host "Back up before deleting anything: Backup-GPO -All -Path <folder>"
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
