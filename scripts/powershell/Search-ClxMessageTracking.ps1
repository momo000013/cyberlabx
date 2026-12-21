<#
.SYNOPSIS
    Traces e-mails through on-premises Exchange: searches the message tracking logs of every transport server and shows each hop, one line per event.

.DESCRIPTION
    Read-only. "I never got the mail" calls. Give a sender, a recipient, a subject part or a
    Message-ID and a time window; the script queries every Exchange server (tracking logs are
    kept per server) and returns the events in time order:
    RECEIVE (accepted), SEND (handed to the next hop or the internet), DELIVER (in the mailbox),
    FAIL (NDR), DEFER (delayed), DROP / BADMAIL, REDIRECT, EXPAND (group expanded)...
    The last event of a message usually tells you where it stopped.
    -Subject filters with a "contains" match; Exchange itself only supports it on the full log,
    so give a sender or recipient too in large organisations to keep it fast.

    Requirements:
    Exchange Management Shell. Message tracking enabled (default). Logs are kept 30 days by default.

.EXAMPLE
    .\Search-ClxMessageTracking.ps1 -Recipient user@cyberlabx.lab -Hours 4

.EXAMPLE
    .\Search-ClxMessageTracking.ps1 -Sender partner@example.com -Subject "invoice" -Hours 48

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $Sender,
    [string] $Recipient,
    [string] $Subject,
    [string] $MessageId,
    [int]    $Hours      = 24,
    [int]    $ResultSize = 5000,
    [string] $OutFile    = "$env:TEMP\clx-message-tracking.csv"
)

if (-not ($Sender -or $Recipient -or $Subject -or $MessageId)) { throw 'Give at least one of -Sender, -Recipient, -Subject, -MessageId.' }

$p = @{ Start = (Get-Date).AddHours(-$Hours); End = Get-Date; ResultSize = $ResultSize; ErrorAction = 'SilentlyContinue' }
if ($Sender)    { $p.Sender = $Sender }
if ($Recipient) { $p.Recipients = $Recipient }
if ($MessageId) { $p.MessageId = $MessageId }
if ($Subject)   { $p.MessageSubject = $Subject }

$servers = Get-TransportService | Select-Object -ExpandProperty Name
$events = foreach ($s in $servers) { Get-MessageTrackingLog -Server $s @p }

$report = $events | Sort-Object Timestamp | ForEach-Object {
    [pscustomobject]@{
        Time       = $_.Timestamp
        Server     = $_.ServerHostname
        Event      = $_.EventId
        Source     = $_.Source
        Sender     = $_.Sender
        Recipients = ($_.Recipients -join '; ')
        Subject    = $_.MessageSubject
        Detail     = (@($_.RecipientStatus) + $_.ConnectorId | Where-Object { $_ }) -join ' | '
        MessageId  = $_.MessageId
        Size       = $_.TotalBytes
    }
}

if (-not $report) { Write-Host 'No tracking event found. Check the time window, and the spelling of the address.'; return }
$report | Format-Table Time, Server, Event, Source, Sender, Recipients, Subject -AutoSize
Write-Host 'Last event per message:'
$report | Group-Object MessageId | ForEach-Object { $_.Group[-1] } | Format-Table Time, Event, Recipients, Detail, Subject -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
