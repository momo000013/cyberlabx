---
title: "Exchange Management Shell"
summary: "Everyday Exchange Server and Exchange Online PowerShell: mailboxes, permissions, quotas, mail flow tracing, queues, databases and server health."
tldr: "Run on-premises commands in the Exchange Management Shell (or a remote session), Exchange Online with Connect-ExchangeOnline. Most work is Get-Mailbox, Get-MailboxStatistics, Add-MailboxPermission, Get-MessageTrackingLog (or Get-MessageTrace online) and Get-Queue."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Exchange PowerShell", url: "https://learn.microsoft.com/en-us/powershell/exchange/exchange-management-shell"}
  - {title: "Microsoft Learn · Connect to Exchange Online PowerShell", url: "https://learn.microsoft.com/en-us/powershell/exchange/connect-to-exchange-online-powershell"}
  - {title: "Microsoft Learn · Get-MessageTrackingLog", url: "https://learn.microsoft.com/en-us/powershell/module/exchange/get-messagetrackinglog"}
  - {title: "Microsoft · Exchange HealthChecker", url: "https://microsoft.github.io/CSS-Exchange/Diagnostics/HealthChecker/"}
---

## Before you start

- You need: Exchange Management Shell (on-premises) or the ExchangeOnlineManagement module (online), with an Exchange role that covers the task.
- Good to know: `Get-` and `Test-` commands only read; `Set-`, `New-`, `Add-` and `Remove-` change mailboxes or mail flow.

## Connect

```powershell run
# Exchange Online (module ExchangeOnlineManagement)
Connect-ExchangeOnline -UserPrincipalName clx.admin@cyberlabx.lab
```

```powershell extract
# On-premises, from an admin workstation without the Exchange tools
$s = New-PSSession -ConfigurationName Microsoft.Exchange -ConnectionUri http://CLX-EX01.cyberlabx.lab/PowerShell/ -Authentication Kerberos
Import-PSSession $s -DisableNameChecking
# ... work ...
Remove-PSSession $s
```

:::cards
## Mailboxes
Get-Mailbox -ResultSize Unlimited | Select-Object DisplayName, PrimarySmtpAddress, Database — list
Get-Mailbox user@cyberlabx.lab | Format-List *Forward* — forwarding settings
Get-MailboxStatistics user@cyberlabx.lab | Select-Object TotalItemSize, ItemCount, LastLogonTime — size
Set-Mailbox user@cyberlabx.lab -ProhibitSendQuota 49GB -ProhibitSendReceiveQuota 50GB -IssueWarningQuota 45GB — quotas
## Permissions
Add-MailboxPermission shared@cyberlabx.lab -User clx.user -AccessRights FullAccess -AutoMapping $true — full access
Get-MailboxPermission shared@cyberlabx.lab | Where-Object { -not $_.IsInherited } — explicit rights
Add-MailboxFolderPermission user@cyberlabx.lab:\Calendar -User clx.user -AccessRights Editor — calendar rights
## Mail flow (on-premises)
Get-MessageTrackingLog -Recipients user@cyberlabx.lab -Start (Get-Date).AddHours(-4) — where did the mail go
Get-Queue — transport queues
Get-TransportService | Get-Queue | Where-Object MessageCount -gt 10 — busy queues
## Mail flow (Exchange Online)
Get-MessageTraceV2 -RecipientAddress user@cyberlabx.lab -StartDate (Get-Date).AddDays(-2) -EndDate (Get-Date) — message trace
## Servers and databases
Get-ExchangeServer | Select-Object Name, Edition, AdminDisplayVersion — versions
Get-MailboxDatabaseCopyStatus * — DAG copy health
Test-ServiceHealth — required services running
Get-ServerComponentState CLX-EX01 — components (after maintenance mode)
:::

## Health check

Run Microsoft's **HealthChecker** on each server before and after every update: build level, missing security updates, TLS settings, known risky configurations.

```powershell run
.\HealthChecker.ps1 -Server CLX-EX01
```

## Pitfalls

- In Exchange Online, `Get-MessageTraceV2` is the newer trace cmdlet. Check the status of the older `Get-MessageTrace` on Microsoft Learn before scripting against it.
- Results from a remote session are **deserialized**: sizes arrive as text. See how [Get-ClxMailboxSizes.ps1](../scripts/get-clxmailboxsizes.html) handles it.
- Keep on-premises Exchange on the **latest Security Update**: Exchange servers are a prime target.

Related scripts: [mailbox sizes](../scripts/get-clxmailboxsizes.html) · [permission audit](../scripts/get-clxmailboxpermissionaudit.html) · [forwarding audit](../scripts/get-clxmailforwardingaudit.html)
