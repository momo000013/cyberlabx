---
title: "Exchange Online basics"
summary: "Exchange Online administration with PowerShell: connecting, recipients, mail flow rules, auto-forwarding control, quarantine, inbox rule and audit log checks."
tldr: "Manage Exchange Online with the ExchangeOnlineManagement module (Connect-ExchangeOnline). Use Get-EXO* cmdlets for speed, block external auto-forwarding in the outbound spam policy, review inbox rules and the unified audit log after any suspected compromise."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · About the Exchange Online PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/exchange/exchange-online-powershell-v2"}
  - {title: "Microsoft Learn · Control automatic external email forwarding", url: "https://learn.microsoft.com/en-us/defender-office-365/outbound-spam-policies-external-email-forwarding"}
  - {title: "Microsoft Learn · Set-HostedOutboundSpamFilterPolicy (AutoForwardingMode)", url: "https://learn.microsoft.com/en-us/powershell/module/exchange/set-hostedoutboundspamfilterpolicy"}
  - {title: "Microsoft Learn · Search-UnifiedAuditLog", url: "https://learn.microsoft.com/en-us/powershell/module/exchange/search-unifiedauditlog"}
  - {title: "Microsoft Learn · Get-MessageTraceV2", url: "https://learn.microsoft.com/en-us/powershell/module/exchange/get-messagetracev2"}
---

## Connect

```powershell run
Install-Module ExchangeOnlineManagement -Scope CurrentUser
Connect-ExchangeOnline -UserPrincipalName clx.admin@cyberlabx.lab
```

Close the session when done: `Disconnect-ExchangeOnline -Confirm:$false`.

:::cards
## Recipients (fast EXO cmdlets)
Get-EXOMailbox -ResultSize Unlimited -Properties ForwardingSmtpAddress | Where-Object ForwardingSmtpAddress — mailboxes forwarding mail
Get-EXOMailboxStatistics user@cyberlabx.lab — size and last logon
Get-EXORecipient -RecipientTypeDetails SharedMailbox — shared mailboxes
## Mail flow
Get-TransportRule | Select-Object Name, State, Priority — mail flow rules
Get-MessageTraceV2 -RecipientAddress user@cyberlabx.lab -StartDate (Get-Date).AddDays(-2) -EndDate (Get-Date) — message trace
Get-QuarantineMessage -RecipientAddress user@cyberlabx.lab — quarantined messages
## Compromise checks
Get-InboxRule -Mailbox user@cyberlabx.lab | Select-Object Name, Enabled, ForwardTo, RedirectTo, DeleteMessage — suspicious rules
Get-HostedOutboundSpamFilterPolicy | Select-Object Name, AutoForwardingMode — external auto-forwarding control
Search-UnifiedAuditLog -StartDate (Get-Date).AddDays(-7) -EndDate (Get-Date) -UserIds user@cyberlabx.lab -ResultSize 500 — what the account did
:::

## Security settings to check

| Setting | Recommended |
|---|---|
| External auto-forwarding | Off (outbound spam policy), with explicit exceptions only |
| Legacy authentication (POP, IMAP, SMTP AUTH) | Off unless a documented need |
| Audit logging | On, and long enough retention for investigations |
| Anti-phishing and Safe Links / Safe Attachments | On, if your licence includes Defender for Office 365 |
| DKIM signing for your domains | On ([SPF, DKIM and DMARC](spf-dkim-dmarc.html)) |

## After a suspected account compromise

1. Reset the password and **revoke sessions** (sign out everywhere in Entra ID).
2. Check and remove malicious **inbox rules** and **forwarding**.
3. Check **mailbox permissions** and **app consents** granted by the user.
4. Search the **audit log** for what was read, sent or deleted.
5. Check whether phishing was sent **from** the account to others.

Related: [forwarding audit script](../scripts/get-clxmailforwardingaudit.html) (works with Exchange Online too)
