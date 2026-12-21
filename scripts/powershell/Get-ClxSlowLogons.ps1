<#
.SYNOPSIS
    Measures how long Group Policy took at user logon and computer startup, from the Group Policy operational log.

.DESCRIPTION
    Read-only. "Logon is slow" is often a Group Policy problem. Windows logs one event per
    processing cycle in Microsoft-Windows-GroupPolicy/Operational:
    - 8000  computer boot policy processing completed, with the time in seconds
    - 8001  user logon policy processing completed, with the time in seconds
    - 8004 / 8005  same for background refreshes (computer / user)
    The duration is in the event data field PolicyElaspedTimeInSeconds (Microsoft's spelling).
    Only cycles longer than -MinSeconds are returned, slowest first.

    Next step for a slow cycle: filter the same log on its ActivityID to see which client-side
    extension (drive maps, printers, scripts, software install...) took the time.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. Remote targets: Remote Event Log Management allowed
    in the firewall, and rights to read the log.

.EXAMPLE
    .\Get-ClxSlowLogons.ps1 -ComputerName CLX-RDS01, CLX-RDS02 -Days 3 -MinSeconds 15

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [int]      $Days         = 7,
    [int]      $MinSeconds   = 10,
    [string]   $OutFile      = "$env:TEMP\clx-slow-logons.csv"
)

$kinds = @{ 8000 = 'Computer startup'; 8001 = 'User logon'; 8004 = 'Computer refresh'; 8005 = 'User refresh' }

$report = foreach ($c in $ComputerName) {
    try {
        $events = Get-WinEvent -ComputerName $c -ErrorAction Stop -FilterHashtable @{
            LogName   = 'Microsoft-Windows-GroupPolicy/Operational'
            Id        = 8000, 8001, 8004, 8005
            StartTime = (Get-Date).AddDays(-$Days)
        }
    } catch {
        if ($_.Exception.Message -notmatch 'No events were found') {
            [pscustomobject]@{ Computer = $c; Time = $null; Kind = 'ERROR'; Seconds = $null; Principal = $_.Exception.Message; ActivityId = $null }
        }
        continue
    }
    foreach ($e in $events) {
        $data = @{}
        ([xml]$e.ToXml()).Event.EventData.Data | ForEach-Object { $data[$_.Name] = $_.'#text' }
        $sec = [int]$data['PolicyElaspedTimeInSeconds']
        if ($sec -lt $MinSeconds) { continue }
        [pscustomobject]@{
            Computer   = $c
            Time       = $e.TimeCreated
            Kind       = $kinds[$e.Id]
            Seconds    = $sec
            Principal  = $data['PrincipalSamName']
            ActivityId = $e.ActivityId
        }
    }
}

if (-not $report) { Write-Host "No Group Policy cycle longer than $MinSeconds s in the last $Days day(s)." -ForegroundColor Green; return }
$report | Sort-Object Seconds -Descending | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
