---
title: "Mail delivery troubleshooting"
summary: "Find why an email was not delivered, was delayed or landed in spam: message tracking, NDR codes, headers, queues, DNS and authentication checks."
tldr: "Trace the message (tracking log or message trace), read the NDR code, then check DNS (MX, SPF, DKIM, DMARC, PTR), queues and blocklists. For spam placement, the Authentication-Results header usually tells you why."
verified: 2026-12-21
sources:
  - {title: "RFC 3463 · Enhanced Mail System Status Codes", url: "https://www.rfc-editor.org/rfc/rfc3463"}
  - {title: "Microsoft Learn · Get-MessageTrackingLog", url: "https://learn.microsoft.com/en-us/powershell/module/exchange/get-messagetrackinglog"}
  - {title: "Microsoft Learn · Get-MessageTraceV2", url: "https://learn.microsoft.com/en-us/powershell/module/exchange/get-messagetracev2"}
  - {title: "MXToolbox", url: "https://mxtoolbox.com/"}
---

## Before you start

- You need: The full bounce message or headers; Exchange administrator rights for trace commands.
- Good to know: Traces and DNS lookups only read; changing connectors or records affects all mail.

## Method

1. **Trace it**: did the message leave? Did it arrive? Where did it stop?
2. **Read the NDR** (bounce): the enhanced code points to the cause.
3. **Check DNS**: MX of the recipient, SPF/DKIM/DMARC of the sender, PTR of the sending IP.
4. **Check queues**: is mail stuck on your side?
5. **Check reputation**: is your IP or domain on a blocklist?

## Common NDR codes

| Code | Meaning | Usual fix |
|---|---|---|
| 5.1.1 | Recipient does not exist | Typo, deleted mailbox, stale autocomplete entry |
| 5.1.10 | Recipient not found (Exchange Online) | Same as above, or a missing alias |
| 5.2.2 | Mailbox full | Recipient must clean up |
| 5.4.1 | Relay access denied | Recipient domain not accepted by that server |
| 5.7.1 | Rejected by policy (not authorised, spam, restriction) | Check the text: SPF/DMARC fail, blocklist, delivery restriction |
| 5.7.26 / 5.7.509 | Authentication failure (DMARC) | Fix SPF/DKIM alignment of the sending service |
| 4.4.7 | Expired in queue | Destination unreachable for too long |
| 4.7.x | Temporary rejection (greylisting, rate limit) | Usually resolves on retry |

## Commands

:::cards
## Exchange on-premises
Get-MessageTrackingLog -Sender clx.user@cyberlabx.lab -Start (Get-Date).AddHours(-6) | Select-Object Timestamp, EventId, Recipients, MessageSubject — what happened to the sender's mail
Get-Queue | Where-Object MessageCount -gt 0 — queues with messages
Get-Message -Queue "CLX-EX01\3" | Select-Object FromAddress, Status, LastError — why messages wait
## Exchange Online
Get-MessageTraceV2 -SenderAddress clx.user@cyberlabx.lab -StartDate (Get-Date).AddDays(-1) -EndDate (Get-Date) — message trace
## DNS
Resolve-DnsName partner.example -Type MX — recipient mail servers
Resolve-DnsName 198.51.100.10 — PTR of your sending IP
:::

## Read the headers

In a received message, look for:

- `Authentication-Results`: `spf=`, `dkim=`, `dmarc=` results.
- `Received`: each hop, bottom to top, with times. A large time gap shows where the delay happened.
- `X-MS-Exchange-Organization-SCL` (Microsoft): spam confidence level.

Paste headers into the [MXToolbox header analyser](https://mxtoolbox.com/EmailHeaders.aspx) for a readable view.

Related: [How email flows](../learn/mail-flow.html) · [SPF, DKIM and DMARC](../learn/spf-dkim-dmarc.html)
