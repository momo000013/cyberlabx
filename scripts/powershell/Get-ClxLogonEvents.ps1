<#
.SYNOPSIS
    Extracts successful and failed logons from the Security log, with logon type, source IP and process, and summarises failures by source.

.DESCRIPTION
    Read-only. Reads Security events:
    - 4624  successful logon
    - 4625  failed logon (with status code: wrong password, unknown user, locked out...)
    - 4672  special privileges assigned (admin-level logon), with -IncludePrivileged
    The filter is done by the event log service (FilterHashtable), not after download, so it stays
    fast on big logs. -LogonType narrows to e.g. 3 (network), 10 (RDP), 2 (interactive).
    Machine accounts (ending in $) and the local system account are left out by default.

    Logon types: 2 interactive, 3 network, 4 batch, 5 service, 7 unlock, 8 network cleartext,
    9 new credentials (runas /netonly), 10 remote interactive (RDP), 11 cached interactive.

    Requirements:
    Run as administrator (the Security log needs it). Remote targets: Remote Event Log
    Management allowed in the firewall.

.EXAMPLE
    .\Get-ClxLogonEvents.ps1 -ComputerName CLX-DC01 -Hours 24 -FailedOnly

.EXAMPLE
    .\Get-ClxLogonEvents.ps1 -LogonType 10 -Hours 72

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [int]      $Hours        = 24,
    [int[]]    $LogonType,
    [switch]   $FailedOnly,
    [switch]   $IncludePrivileged,
    [int]      $MaxEvents    = 20000,
    [string]   $OutFile      = "$env:TEMP\clx-logon-events.csv"
)

# Most common 4625 status / sub-status codes
$status = @{
    '0xc000006a' = 'Wrong password'; '0xc0000064' = 'Unknown user'; '0xc0000234' = 'Account locked out'
    '0xc0000072' = 'Account disabled'; '0xc000006f' = 'Outside logon hours'; '0xc0000070' = 'Workstation restriction'
    '0xc0000071' = 'Password expired'; '0xc0000193' = 'Account expired'; '0xc0000224' = 'Password must change'
    '0xc000015b' = 'Logon type not granted'; '0xc000006d' = 'Bad user name or password'
}

$ids = if ($FailedOnly) { @(4625) } else { @(4624, 4625) }
if ($IncludePrivileged) { $ids += 4672 }

$report = foreach ($c in $ComputerName) {
    try {
        $events = Get-WinEvent -ComputerName $c -MaxEvents $MaxEvents -ErrorAction Stop -FilterHashtable @{
            LogName = 'Security'; Id = $ids; StartTime = (Get-Date).AddHours(-$Hours) }
    } catch {
        if ($_.Exception.Message -notmatch 'No events were found') { Write-Warning "$c : $($_.Exception.Message)" }
        continue
    }
    foreach ($e in $events) {
        $d = @{}
        ([xml]$e.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }
        $user = $d['TargetUserName'] ; if ($e.Id -eq 4672) { $user = $d['SubjectUserName'] }
        if ($user -like '*$' -or $user -in 'SYSTEM', 'LOCAL SERVICE', 'NETWORK SERVICE', 'ANONYMOUS LOGON', '-') { continue }
        $lt = [int]$d['LogonType']
        if ($LogonType -and $e.Id -ne 4672 -and $lt -notin $LogonType) { continue }
        $code = if ($d['SubStatus'] -and $d['SubStatus'] -ne '0x0') { $d['SubStatus'] } else { $d['Status'] }
        [pscustomobject]@{
            Computer  = $c
            Time      = $e.TimeCreated
            Event     = $e.Id
            Result    = switch ($e.Id) { 4624 { 'Success' } 4625 { 'Failed' } 4672 { 'Privileged' } }
            User      = "$($d['TargetDomainName'])\$user".TrimStart('\')
            LogonType = if ($e.Id -eq 4672) { $null } else { $lt }
            SourceIP  = $d['IpAddress']
            SourceHost= $d['WorkstationName']
            Process   = $d['ProcessName']
            Reason    = if ($e.Id -eq 4625 -and $code) { "$($status[$code.ToLower()]) ($code)".Trim() } else { $null }
        }
    }
}

if (-not $report) { Write-Host "No matching logon event."; return }
$report | Sort-Object Time -Descending | Select-Object -First 50 | Format-Table Time, Computer, Result, User, LogonType, SourceIP, Reason -AutoSize
$failed = $report | Where-Object Result -eq 'Failed'
if ($failed) {
    Write-Host "Failed logons by source:" -ForegroundColor Yellow
    $failed | Group-Object SourceIP, User | Sort-Object Count -Descending | Select-Object -First 20 Count, Name | Format-Table -AutoSize
}
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$(@($report).Count) event(s). Report: $OutFile"
