<#
.SYNOPSIS
    Finds mailboxes that forward mail, by mailbox setting or by inbox rule.

.DESCRIPTION
    Read-only. Automatic forwarding to outside addresses is a classic sign of a
    compromised account and a data-leak risk. The script reports:
      - mailbox forwarding (ForwardingAddress / ForwardingSmtpAddress)
      - with -IncludeInboxRules: inbox rules that forward, redirect or forward as attachment
    Checking inbox rules opens every mailbox: it is slow on large organisations.

    Requirements:
    Exchange Management Shell, or ExchangeOnlineManagement (Connect-ExchangeOnline).

.EXAMPLE
    .\Get-ClxMailForwardingAudit.ps1

.EXAMPLE
    .\Get-ClxMailForwardingAudit.ps1 -IncludeInboxRules

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [switch] $IncludeInboxRules,
    [string] $OutFile = "$env:TEMP\clx-mail-forwarding.csv"
)

$mailboxes = Get-Mailbox -ResultSize Unlimited

# 1. Forwarding set on the mailbox itself
$report = @($mailboxes | Where-Object { $_.ForwardingAddress -or $_.ForwardingSmtpAddress } | ForEach-Object {
    [pscustomobject]@{
        Mailbox     = $_.PrimarySmtpAddress
        Source      = 'Mailbox setting'
        Rule        = ''
        ForwardTo   = "$($_.ForwardingAddress) $($_.ForwardingSmtpAddress)".Trim()
        KeepCopy    = $_.DeliverToMailboxAndForward
    }
})

# 2. Inbox rules (optional, slow)
if ($IncludeInboxRules) {
    foreach ($mbx in $mailboxes) {
        Get-InboxRule -Mailbox $mbx.Identity -WarningAction SilentlyContinue -ErrorAction SilentlyContinue |
            Where-Object { $_.Enabled -and ($_.ForwardTo -or $_.ForwardAsAttachmentTo -or $_.RedirectTo) } |
            ForEach-Object {
                $report += [pscustomobject]@{
                    Mailbox   = $mbx.PrimarySmtpAddress
                    Source    = 'Inbox rule'
                    Rule      = $_.Name
                    ForwardTo = (@($_.ForwardTo) + @($_.ForwardAsAttachmentTo) + @($_.RedirectTo) | Where-Object { $_ }) -join '; '
                    KeepCopy  = -not $_.DeleteMessage
                }
            }
    }
}

$report | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$($report.Count) forwarding entr(y/ies). Report: $OutFile"
