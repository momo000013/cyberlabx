---
title: "How email flows (SMTP, MX)"
summary: "The path of an email from sender to recipient: submission, MX lookup, SMTP relay between servers, delivery, and how clients read mail."
tldr: "The client submits mail to its server (port 587), the server looks up the recipient domain's MX record and delivers over SMTP port 25, the receiving server checks SPF/DKIM/DMARC and delivers to the mailbox, the user reads it with IMAP, Exchange/Outlook protocols or webmail."
verified: 2026-12-21
sources:
  - {title: "RFC 5321 · Simple Mail Transfer Protocol", url: "https://www.rfc-editor.org/rfc/rfc5321"}
  - {title: "RFC 5322 · Internet Message Format", url: "https://www.rfc-editor.org/rfc/rfc5322"}
  - {title: "RFC 6409 · Message Submission for Mail", url: "https://www.rfc-editor.org/rfc/rfc6409"}
  - {title: "RFC 8314 · Cleartext Considered Obsolete (TLS for mail submission and access)", url: "https://www.rfc-editor.org/rfc/rfc8314"}
  - {title: "RFC 3463 · Enhanced Mail System Status Codes", url: "https://www.rfc-editor.org/rfc/rfc3463"}
  - {title: "Microsoft Learn · Mail flow and the transport pipeline (Exchange Server)", url: "https://learn.microsoft.com/en-us/exchange/mail-flow/mail-flow"}
---

## The path of one email

![mail flow diagram](../img/mail-flow.svg)


1. **Submit**: the mail client (MUA) sends the message to its own server (MSA), authenticated, on port **587** (STARTTLS) or **465** (implicit TLS).
2. **Look up**: the sending server (MTA) asks DNS for the **MX** records of the recipient domain, and takes the lowest preference number first.
3. **Relay**: it connects to that server on port **25** and speaks SMTP: `EHLO`, `STARTTLS`, `MAIL FROM`, `RCPT TO`, `DATA`.
4. **Check**: the receiving server checks reputation, SPF, DKIM, DMARC, spam and malware.
5. **Deliver**: the message goes into the mailbox (MDA).
6. **Read**: the user reads it with IMAP (993), POP3 (995), Exchange protocols (MAPI over HTTP, EWS, ActiveSync) or webmail.

## Envelope vs header

| | Envelope (SMTP) | Header (message) |
|---|---|---|
| Sender | `MAIL FROM` (return path, bounces go there) | `From:` (what the user sees) |
| Recipient | `RCPT TO` | `To:`, `Cc:` |
| Checked by | SPF | DMARC alignment, DKIM signature |

Phishing often plays on the difference: a valid envelope sender with a fake `From:`. DMARC is what ties them together. See [SPF, DKIM and DMARC](spf-dkim-dmarc.html).

## Status codes

| Code | Meaning | Example |
|---|---|---|
| 2xx | Accepted | `250 2.0.0 OK` |
| 4xx | Temporary failure, the sender retries | `451 4.7.1` greylisting |
| 5xx | Permanent failure, a bounce (NDR) is sent | `550 5.1.1` user unknown, `550 5.7.1` rejected by policy |

## Commands

:::cards
## DNS
Resolve-DnsName cyberlabx.lab -Type MX — mail servers of a domain
dig cyberlabx.lab MX +short — Linux
## Test SMTP
Test-NetConnection mx1.cyberlabx.lab -Port 25 — port open?
openssl s_client -connect mx1.cyberlabx.lab:25 -starttls smtp — TLS and certificate
:::

## Inside Exchange Server

On an Exchange Mailbox server, one message crosses several transport services:

| Service | Role |
|---|---|
| **Front End Transport** | Stateless SMTP proxy for mail from and to the internet. No content inspection, no queue |
| **Transport** | All SMTP routing, categorisation and content inspection (transport rules, anti-malware). Never talks to the mailbox databases |
| **Mailbox Transport Submission** | Takes outgoing mail from the local mailbox database (RPC) and hands it to Transport over SMTP |
| **Mailbox Transport Delivery** | Receives mail from Transport over SMTP and writes it into the local mailbox database (RPC) |
| **Edge Transport** (optional) | Same job as Transport, on a server in the DMZ that talks to the internet |

To follow a message through these hops, use [Search-ClxMessageTracking](../scripts/search-clxmessagetracking.html); for queues, `Get-Queue` in the [Exchange cheat sheet](../commands/exchange-shell.html).

## Pitfalls

- Many ISPs and clouds block **outbound port 25** from customer machines: servers must send through a relay or smart host.
- An **open relay** (accepts mail for anyone, from anyone) is abused within hours. Only relay for authenticated users or known IPs.
- Reverse DNS (PTR) of your sending IP should match your server name: many receivers check it.

Related: [Mail delivery troubleshooting](../troubleshoot/mail-troubleshooting.html) · [Exchange Management Shell](../commands/exchange-shell.html)
