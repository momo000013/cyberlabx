<#
.SYNOPSIS
    Checks DFS Replication health: group and member state, connections, backlog per connection and the DFSR events that mean "replication stopped".

.DESCRIPTION
    Read-only. For every replication group it reports one row per check:
    - Group, replicated folder and membership state (disabled, not Normal, read-only members are shown).
    - Connections: a disabled connection means no replication in that direction.
    - Backlog: files waiting to replicate from the source to the destination, per replicated folder.
      Get-DfsrBacklog lists at most 100 files. A count of 100 therefore means "100 or more".
      A backlog is latency, not always a fault: it grows during large changes and the initial sync.
      A backlog that only grows from one run to the next means replication is stuck.
    - Events in the "DFS Replication" log of each member, for the last -EventDays days:
      2213 (unexpected shutdown, replication paused until an administrator resumes it),
      2104 and 2004 (database error or replication stopped on a volume): FAIL.
      2212 (unexpected shutdown detected): WARN.
    Status values: OK, WARN, FAIL, CHECK (the check itself could not run, for example a member is unreachable).
    DFS Replication is not a backup: this report shows that files move, not that they are protected.

    Requirements:
    DFSR PowerShell module (RSAT: DFS Management Tools) and rights to read the replication groups.
    Remote event log access (RPC/Event Log Remote Management firewall rules) to the members.

.PARAMETER GroupName
    Replication group name or wildcard. Default: all groups.

.PARAMETER IncludeSysvol
    Also check the "Domain System Volume" group (SYSVOL on domain controllers).

.PARAMETER EventDays
    How many days of the DFS Replication log to read. Default 7.

.PARAMETER BacklogWarning
    Backlog file count from which a connection is reported as WARN. Default 50.

.PARAMETER OutFile
    CSV report. Default: clx-dfsr-health.csv in the temp folder.

.EXAMPLE
    .\Get-ClxDfsrHealth.ps1

.EXAMPLE
    .\Get-ClxDfsrHealth.ps1 -GroupName 'Files*' -EventDays 30 -BacklogWarning 20 -OutFile C:\Temp\dfsr.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $GroupName = '*',
    [switch] $IncludeSysvol,
    [int]    $EventDays = 7,
    [int]    $BacklogWarning = 50,
    [string] $OutFile = "$env:TEMP\clx-dfsr-health.csv"
)

Import-Module DFSR -ErrorAction Stop

$rows = New-Object System.Collections.Generic.List[object]
function Add-Row($group, $folder, $computer, $check, $status, $detail) {
    $rows.Add([pscustomobject]@{
        Group = $group; Folder = $folder; Computer = $computer
        Check = $check; Status = $status; Detail = $detail
    })
}

$groupArgs = @{ GroupName = $GroupName }
if ($IncludeSysvol) { $groupArgs.IncludeSysvol = $true }
$groups = @(Get-DfsReplicationGroup @groupArgs)
if (-not $groups) { Write-Host "No replication group found for '$GroupName'." -ForegroundColor Yellow; return }

$members = @{}      # computers whose event log is read once
foreach ($g in $groups) {
    $gn = $g.GroupName
    if ("$($g.State)" -ne 'Normal') { Add-Row $gn '' '' 'Group' 'WARN' "Group state is $($g.State)" }

    $folders = @(Get-DfsReplicatedFolder -GroupName $gn)
    foreach ($f in $folders) {
        if ("$($f.State)" -ne 'Normal') { Add-Row $gn $f.FolderName '' 'Folder' 'WARN' "Replicated folder state is $($f.State)" }
    }

    foreach ($m in @(Get-DfsrMembership -GroupName $gn)) {
        $members[$m.ComputerName] = $true
        if (-not $m.Enabled) {
            Add-Row $gn $m.FolderName $m.ComputerName 'Membership' 'WARN' 'Membership is disabled: this member does not replicate this folder'
        } elseif ("$($m.State)" -ne 'Normal') {
            Add-Row $gn $m.FolderName $m.ComputerName 'Membership' 'WARN' "Membership state is $($m.State)"
        } else {
            $ro = ''
            if ($m.ReadOnly) { $ro = ' (read-only member)' }
            Add-Row $gn $m.FolderName $m.ComputerName 'Membership' 'OK' ("Enabled, state Normal" + $ro)
        }
    }

    foreach ($c in @(Get-DfsrConnection -GroupName $gn)) {
        $dir = "$($c.SourceComputerName) -> $($c.DestinationComputerName)"
        if (-not $c.Enabled) {
            Add-Row $gn '' $c.DestinationComputerName 'Connection' 'FAIL' "$dir is disabled: no replication in this direction"
            continue
        }
        Add-Row $gn '' $c.DestinationComputerName 'Connection' 'OK' "$dir enabled"
        foreach ($f in $folders) {
            try {
                $b = @(Get-DfsrBacklog -GroupName $gn -FolderName $f.FolderName `
                        -SourceComputerName $c.SourceComputerName -DestinationComputerName $c.DestinationComputerName -ErrorAction Stop)
                $n = $b.Count
                $note = ''
                if ($n -ge 100) { $note = ' or more (the cmdlet lists at most 100 files)' }
                $status = 'OK'
                if ($n -ge $BacklogWarning) { $status = 'WARN' }
                Add-Row $gn $f.FolderName $c.DestinationComputerName 'Backlog' $status "$n file(s) waiting, $dir$note"
            } catch {
                Add-Row $gn $f.FolderName $c.DestinationComputerName 'Backlog' 'CHECK' "Cannot read the backlog $dir : $($_.Exception.Message)"
            }
        }
    }
}

# DFS Replication log, once per member
$start = (Get-Date).AddDays(-$EventDays)
$failIds = 2004, 2104, 2213
$warnIds = 2212
foreach ($computer in ($members.Keys | Sort-Object)) {
    try {
        $ev = @(Get-WinEvent -ComputerName $computer -ErrorAction Stop -FilterHashtable @{
                LogName = 'DFS Replication'; Id = ($failIds + $warnIds); StartTime = $start })
    } catch {
        if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') { $ev = @() }
        else {
            Add-Row '' '' $computer 'Events' 'CHECK' "Cannot read the DFS Replication log: $($_.Exception.Message)"
            continue
        }
    }
    if (-not $ev) { Add-Row '' '' $computer 'Events' 'OK' "No event 2004, 2104, 2212 or 2213 in the last $EventDays day(s)"; continue }
    foreach ($grp in ($ev | Group-Object Id)) {
        $last = ($grp.Group | Sort-Object TimeCreated -Descending | Select-Object -First 1).TimeCreated
        $status = 'WARN'
        if ([int]$grp.Name -in $failIds) { $status = 'FAIL' }
        Add-Row '' '' $computer 'Events' $status ("Event $($grp.Name) x$($grp.Count), last $($last.ToString('yyyy-MM-dd HH:mm'))")
    }
}

$rank = @{ FAIL = 0; CHECK = 1; WARN = 2; OK = 3 }
$report = $rows | Sort-Object @{ Expression = { $rank[$_.Status] } }, Group, Folder, Computer
$report | Where-Object Status -ne 'OK' | Format-Table Status, Group, Folder, Computer, Check, Detail -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
$cnt = $report | Group-Object Status | ForEach-Object { "$($_.Name)=$($_.Count)" }
Write-Host ("Checks: " + ($cnt -join ', ') + ". Report: $OutFile")
if ($report | Where-Object { $_.Check -eq 'Events' -and $_.Detail -like 'Event 2213*' }) {
    Write-Host "Event 2213: replication is paused after an unexpected shutdown. Back up the data first, then resume replication as the event text and Microsoft describe."
}
