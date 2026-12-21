<#
.SYNOPSIS
    Lists Veeam Backup & Replication restore points per job and machine: newest point, number of points, size, repository, and machines with no recent point.

.DESCRIPTION
    Read-only. "Can we restore CLX-SQL01 from yesterday?" The script reads every backup
    (or the ones matching -Job) and returns, per machine:
    - number of restore points, oldest and newest, and the type of the newest (Full / Increment)
    - size on disk of the backup files when Veeam exposes it
    - the repository holding the chain
    Machines whose newest point is older than -MaxAgeHours are flagged.
    It never deletes or changes anything. Immutable or hardened repositories must be cleaned by
    Veeam retention, never by hand.

    Requirements:
    Veeam Backup & Replication console or server with the Veeam.Backup.PowerShell module (v11 and later).
    Veeam Backup Viewer role or higher.

.EXAMPLE
    .\Get-ClxVeeamRestorePoints.ps1

.EXAMPLE
    .\Get-ClxVeeamRestorePoints.ps1 -Job "CLX-Daily*" -MaxAgeHours 26

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $Job = '*',
    [int]    $MaxAgeHours = 26,
    [string] $OutFile = "$env:TEMP\clx-veeam-restore-points.csv"
)

Import-Module Veeam.Backup.PowerShell -ErrorAction Stop -WarningAction SilentlyContinue

$report = foreach ($b in Get-VBRBackup | Where-Object { $_.JobName -like $Job -or $_.Name -like $Job }) {
    $repo = try { $b.GetRepository().Name } catch { $null }
    $points = Get-VBRRestorePoint -Backup $b
    foreach ($g in $points | Group-Object Name) {
        $sorted = $g.Group | Sort-Object CreationTime
        $last   = $sorted[-1]
        $size   = 0
        foreach ($p in $sorted) { try { $size += $p.GetStorage().Stats.BackupSize } catch {} }
        $age = ((Get-Date) - $last.CreationTime).TotalHours
        [pscustomobject]@{
            Job         = $b.JobName
            Machine     = $g.Name
            Points      = $g.Count
            Oldest      = $sorted[0].CreationTime
            Newest      = $last.CreationTime
            NewestType  = $last.Type
            SizeGB      = if ($size) { [math]::Round($size / 1GB, 1) } else { $null }
            Repository  = $repo
            Stale       = $age -gt $MaxAgeHours
        }
    }
}

if (-not $report) { Write-Host 'No restore point found.'; return }
$report | Sort-Object Job, Machine | Format-Table Job, Machine, Points, Newest, NewestType, SizeGB, Repository, Stale -AutoSize
$stale = @($report | Where-Object Stale)
if ($stale) { Write-Host "$($stale.Count) machine(s) without a restore point in the last $MaxAgeHours h." -ForegroundColor Yellow }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
