<#
.SYNOPSIS
    Lists the non-Microsoft scheduled tasks of a server: what they run, as which account, their last result and next run.

.DESCRIPTION
    Read-only. Scheduled tasks are where old scripts, forgotten service accounts and persistence
    from attackers hide. Tasks under \Microsoft\ are left out unless -IncludeMicrosoft.
    The report flags:
    - tasks that run as a named user (their password is stored, and breaks when it changes)
    - tasks whose last result is not 0 (0x0 = success, 0x41301 = still running, 0x41303 = has not run yet)
    - tasks that run something from a user, temp or public folder, or an encoded PowerShell command

    Requirements:
    Windows 8 / Server 2012 or later (ScheduledTasks module). Run as administrator.
    Remote targets: WinRM (CIM session).

.EXAMPLE
    .\Get-ClxScheduledTaskReport.ps1 -ComputerName CLX-SQL01, CLX-EX01

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [switch]   $IncludeMicrosoft,
    [string]   $OutFile      = "$env:TEMP\clx-scheduled-tasks.csv"
)

$builtIn = 'SYSTEM', 'LOCAL SERVICE', 'NETWORK SERVICE', 'NT AUTHORITY\SYSTEM', 'S-1-5-18', 'S-1-5-19', 'S-1-5-20', 'INTERACTIVE', 'Users', 'Administrators'

$report = foreach ($c in $ComputerName) {
    try { $s = New-CimSession -ComputerName $c -ErrorAction Stop } catch { Write-Warning "$c : $($_.Exception.Message)"; continue }
    $tasks = Get-ScheduledTask -CimSession $s
    if (-not $IncludeMicrosoft) { $tasks = $tasks | Where-Object { $_.TaskPath -notlike '\Microsoft\*' } }
    foreach ($t in $tasks) {
        $i   = $t | Get-ScheduledTaskInfo -ErrorAction SilentlyContinue
        $run = ($t.Actions | ForEach-Object { ("$($_.Execute) $($_.Arguments)").Trim() }) -join ' | '
        $usr = $t.Principal.UserId
        $flags = @()
        if ($usr -and $usr -notin $builtIn -and $t.Principal.LogonType -eq 'Password') { $flags += 'Stored password' }
        if ($i -and $i.LastTaskResult -notin 0, 267009, 267011) { $flags += ('Last result 0x{0:X}' -f $i.LastTaskResult) }
        if ($run -match '\\(AppData|Temp|Users\\Public)\\|-enc(odedcommand)?\s') { $flags += 'Suspicious command' }
        [pscustomobject]@{
            Computer   = $c
            Task       = "$($t.TaskPath)$($t.TaskName)"
            State      = $t.State
            RunAs      = $usr
            LogonType  = $t.Principal.LogonType
            LastRun    = $i.LastRunTime
            LastResult = if ($i) { '0x{0:X}' -f $i.LastTaskResult } else { $null }
            NextRun    = $i.NextRunTime
            Command    = $run
            Flags      = $flags -join '; '
        }
    }
    Remove-CimSession $s
}

$report | Sort-Object Computer, Task | Format-Table Computer, Task, State, RunAs, LastResult, Flags -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$(@($report | Where-Object Flags).Count) task(s) with a flag. Report: $OutFile"
