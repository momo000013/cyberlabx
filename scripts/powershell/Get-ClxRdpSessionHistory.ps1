<#
.SYNOPSIS
    Shows who connected to a server by RDP, from where and when: logon, reconnect, disconnect and logoff.

.DESCRIPTION
    Read-only. Reads Microsoft-Windows-TerminalServices-LocalSessionManager/Operational:
    - 21  session logon succeeded
    - 22  shell start notification received
    - 23  session logoff succeeded
    - 24  session has been disconnected
    - 25  session reconnection succeeded
    Each event carries the user, the session ID and the source address. "LOCAL" as the source
    means a console logon.
    Use it to answer "who was on this server last night" or to spot RDP from unexpected IPs.
    For failed RDP logons, look at Security event 4625 with logon type 10 (Get-ClxLogonEvents).

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. Remote targets: Remote Event Log Management allowed
    in the firewall.

.EXAMPLE
    .\Get-ClxRdpSessionHistory.ps1 -ComputerName CLX-RDS01 -Days 2

.EXAMPLE
    .\Get-ClxRdpSessionHistory.ps1 -ComputerName CLX-EX01 -User clx.admin

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [int]      $Days         = 7,
    [string]   $User,
    [string]   $OutFile      = "$env:TEMP\clx-rdp-sessions.csv"
)

$names = @{ 21 = 'Logon'; 22 = 'Shell start'; 23 = 'Logoff'; 24 = 'Disconnect'; 25 = 'Reconnect' }

$report = foreach ($c in $ComputerName) {
    try {
        $events = Get-WinEvent -ComputerName $c -ErrorAction Stop -FilterHashtable @{
            LogName   = 'Microsoft-Windows-TerminalServices-LocalSessionManager/Operational'
            Id        = 21, 22, 23, 24, 25
            StartTime = (Get-Date).AddDays(-$Days)
        }
    } catch {
        if ($_.Exception.Message -notmatch 'No events were found') {
            [pscustomobject]@{ Computer = $c; Time = $null; Action = 'ERROR'; User = $_.Exception.Message; Session = $null; Source = $null }
        }
        continue
    }
    foreach ($e in $events) {
        # These events keep their data under UserData/EventXML, not EventData
        $x = ([xml]$e.ToXml()).Event.UserData.EventXML
        if ($User -and $x.User -notlike "*$User*") { continue }
        [pscustomobject]@{
            Computer = $c
            Time     = $e.TimeCreated
            Action   = $names[$e.Id]
            User     = $x.User
            Session  = $x.SessionID
            Source   = $x.Address
        }
    }
}

if (-not $report) { Write-Host "No RDP session event found."; return }
$report | Sort-Object Time -Descending | Format-Table -AutoSize
$report | Where-Object { $_.Action -eq 'Logon' -and $_.Source -and $_.Source -ne 'LOCAL' } |
    Group-Object Source | Sort-Object Count -Descending |
    Select-Object @{ n = 'Source'; e = { $_.Name } }, Count | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
