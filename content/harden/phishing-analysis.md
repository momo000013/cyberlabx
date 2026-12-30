---
title: "Analyse a suspicious email"
summary: "Step-by-step analysis of a reported phishing email: get the original message, read the headers (SPF, DKIM, DMARC, Received), check links and attachments safely, find other recipients and clean up."
tldr: "Get the original .eml or .msg, not a forward. Read the Authentication-Results header and the Received chain to see where it really came from. Check links and attachments in a sandbox or reputation service, never by clicking. Then search who else got it, remove it everywhere and block the sender, domain or URL."
verified: 2026-12-22
attack: [T1566.001, T1566.002, T1204]
sources:
  - {title: "Microsoft Learn · Anti-spam message headers in Microsoft 365", url: "https://learn.microsoft.com/en-us/defender-office-365/message-headers-eop-mdo"}
  - {title: "Microsoft Learn · Message Header Analyzer", url: "https://mha.azurewebsites.net/"}
  - {title: "RFC 8601 · Authentication-Results header field", url: "https://www.rfc-editor.org/rfc/rfc8601"}
  - {title: "Microsoft Learn · Search for and delete email messages", url: "https://learn.microsoft.com/en-us/purview/ediscovery-search-for-and-delete-email-messages"}
  - {title: "CISA · Avoiding social engineering and phishing attacks", url: "https://www.cisa.gov/news-events/news/avoiding-social-engineering-and-phishing-attacks"}
---

## Before you start

- You need: the original message as an attachment (.eml or .msg), access to message trace or tracking, and rights to search and delete mail.
- Good to know: never open links or attachments on your own workstation. Use a sandbox, an isolated VM or reputation services.

## Step 1: get the original

- Ask the user to use the *Report* button, or to forward **as attachment**. A normal forward loses the headers.
- In Outlook: *File > Properties > Internet headers*. In OWA: *... > View > View message details*.

## Step 2: read the headers

| Header | What to check |
|---|---|
| `From` | Display name vs real address: "IT Service Desk" from a free mail domain |
| `Reply-To` | Different from From: replies go to the attacker |
| `Return-Path` | Envelope sender used for SPF |
| `Authentication-Results` | `spf=`, `dkim=`, `dmarc=` results and the domains checked |
| `Received` (read bottom up) | The first server outside your network is the real origin: IP and host name |
| `X-MS-Exchange-Organization-SCL` | Microsoft spam confidence level (-1 to 9) |
| `X-Forefront-Antispam-Report` | `CIP` (connecting IP), `SFV`, `CAT` (category such as PHSH) |
| `Message-ID` | Domain that created the message; random or mismatched domains are a hint |

Paste the headers into the Microsoft Message Header Analyzer for a readable view.

- `dmarc=pass` only says the domain was not spoofed. Attackers send from their own look-alike domain (`cyberlabx-support.com`) with a perfect pass.
- `spf=fail` or `dmarc=fail` with your own domain in From means someone spoofs you: check your DMARC policy.

## Step 3: links and attachments, safely

| Item | How to check |
|---|---|
| Link | Copy it as text (right-click, copy link). Decode safe links and URL shorteners. Check the domain age and reputation (urlscan.io, VirusTotal) |
| Attachment | Get the SHA-256 hash and search it first (`Get-FileHash file.docm`). Upload to a sandbox only if the file is not sensitive company data |
| QR code | Decode it offline; it is just a link that bypasses link scanning |
| HTML attachment | Often a local fake login page: open it as text, look for form `action` URLs |

## Step 4: scope and clean up

:::cards
## Exchange Online / Microsoft 365
Get-MessageTraceV2 -SenderAddress attacker@example.com -StartDate (Get-Date).AddDays(-2) — who received mail from this sender
Get-MessageTraceV2 -Subject "Invoice overdue" -StartDate (Get-Date).AddDays(-2) — same subject
New-TenantAllowBlockListItems -ListType Sender -Block -Entries attacker@example.com -NoExpiration — block the sender
New-TenantAllowBlockListItems -ListType Url -Block -Entries "login-cyberlabx.example.com" -NoExpiration — block the URL
## Exchange Server
Get-MessageTrackingLog -Sender attacker@example.com -Start (Get-Date).AddDays(-2) -ResultSize Unlimited — who received it
:::

- Remove the message from all mailboxes (Defender *Threat Explorer > Take action*, or a Purview content search with purge).
- Users who clicked: reset password, revoke sessions, check MFA methods and inbox rules created recently.
- Users who opened an attachment: isolate the machine with the EDR and investigate.

## Pitfalls

- A forwarded phishing mail in the helpdesk mailbox is itself dangerous: handle it like the original.
- Do not reply to the sender or visit the link from the company network: it confirms the address is read.
- Look for new inbox rules (forward to external, move to RSS folder): attackers use them to hide replies after a successful login.

## Related scripts and tools

- [SPF, DKIM and DMARC](../learn/spf-dkim-dmarc.html) and the [email security check tool](../tools/email-security-check.html).
- Script [Search-ClxMessageTracking](../scripts/search-clxmessagetracking.html): find every recipient on Exchange Server.

## Check yourself

:::quiz
? The message passes SPF, DKIM and DMARC. Is it safe?
* Yes, the sender is verified
+ No, it only shows that the domain is the real one for that sender
> An attacker can own a look-alike domain with correct records, or use a stolen mailbox.
? A user clicked and typed a password. What comes first?
+ Reset the password and revoke the open sessions
* Delete the message
* Wait for the analysis
> A new password alone is not enough: a session that is already open can stay valid.
? Where do you open a suspicious attachment?
* On your own computer, with the antivirus on
+ In an isolated analysis environment
> Do not upload it to a public service if it can hold personal or company data.
:::
