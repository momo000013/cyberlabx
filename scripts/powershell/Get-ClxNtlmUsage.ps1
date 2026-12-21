<#
.SYNOPSIS
    Finds who still authenticates with NTLMv1 or LM (or NTLM at all), from which machine, by reading logon events on domain controllers or a WEF collector.

.DESCRIPTION
    Read-only. NTLMv1 and LM can be cracked or relayed easily; before you block them with
    "Network security: LAN Manager authentication level = Send NTLMv2 response only. Refuse LM & NTLM"
    you need to know what still uses them. Every successful logon (Security event 4624) records:
    - AuthenticationPackageName : NTLM, Kerberos, Negotiate
    - LmPackageName             : LM, NTLM V1, NTLM V2 (only for NTLM logons)
    The script filters these events with an XPath query on the event log service, so only the
    matching events travel over the network, and then groups them by account and source machine.
    -Package picks which NTLM flavours to report: 'NTLM V1','LM' by default, add 'NTLM V2' to
    see all NTLM before moving to Kerberos-only.
    Note: when NTLM is used on a member server with a local account, only that server logs it.

    Requirements:
    Run as administrator (Security log). Remote targets: Remote Event Log Management allowed in
    the firewall. Use -LogName ForwardedEvents to read a Windows Event Forwarding collector.

.EXAMPLE
    .\Get-ClxNtlmUsage.ps1 -Hours 24

.EXAMPLE
    .\Get-ClxNtlmUsage.ps1 -ComputerName CLX-WEC01 -LogName ForwardedEvents -Hours 168 -Package 'LM', 'NTLM V1', 'NTLM V2'

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName,
    [string]   $LogName = 'Security',
    [int]      $Hours   = 24,
    [ValidateSet('LM', 'NTLM V1', 'NTLM V2')]
    [string[]] $Package = @('NTLM V1', 'LM'),
    [int]      $MaxEvents = 50000,
    [string]   $OutFile = "$env:TEMP\clx-ntlm-usage.csv"
)

if (-not $ComputerName) {
    Import-Module ActiveDirectory -ErrorAction Stop
    $ComputerName = (Get-ADDomainController -Filter *).HostName
}

$ms  = [int64]$Hours * 3600 * 1000
$lm  = ($Package | ForEach-Object { "Data[@Name='LmPackageName']='$_'" }) -join ' or '
$xp  = "*[System[(EventID=4624) and TimeCreated[timediff(@SystemTime) <= $ms]]] and *[EventData[$lm]]"

$report = foreach ($c in $ComputerName) {
    try {
        $events = Get-WinEvent -ComputerName $c -LogName $LogName -FilterXPath $xp -MaxEvents $MaxEvents -ErrorAction Stop
    } catch {
        if ($_.Exception.Message -notmatch 'No events were found') { Write-Warning "$c : $($_.Exception.Message)" }
        continue
    }
    foreach ($e in $events) {
        $d = @{}
        ([xml]$e.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }
        [pscustomobject]@{
            Server      = $e.MachineName
            Time        = $e.TimeCreated
            Package     = $d['LmPackageName']
            Account     = "$($d['TargetDomainName'])\$($d['TargetUserName'])"
            Workstation = $d['WorkstationName']
            SourceIP    = $d['IpAddress']
            LogonType   = $d['LogonType']
            Process     = $d['ProcessName']
        }
    }
}

if (-not $report) { Write-Host "No $($Package -join '/') logon in the last $Hours hour(s)." -ForegroundColor Green; return }
Write-Host 'By account, source and package:'
$report | Group-Object Package, Account, Workstation, SourceIP | Sort-Object Count -Descending |
    Select-Object Count, @{ n = 'Package / Account / Workstation / IP'; e = { $_.Name } },
                  @{ n = 'Last'; e = { ($_.Group | Sort-Object Time -Descending | Select-Object -First 1).Time } } |
    Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$(@($report).Count) event(s). Report: $OutFile"
