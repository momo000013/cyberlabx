---
title: "SPF, DKIM and DMARC"
summary: "What each email authentication record does, how they work together, example DNS records, and a safe rollout plan to p=reject."
tldr: "SPF lists the servers allowed to send for your domain. DKIM signs messages with a key published in DNS. DMARC requires that SPF or DKIM passes and matches the visible From domain, and tells receivers what to do otherwise. Roll out DMARC from p=none to p=reject using the reports."
verified: 2026-12-21
sources:
  - {title: "RFC 7208 · Sender Policy Framework (SPF)", url: "https://www.rfc-editor.org/rfc/rfc7208"}
  - {title: "RFC 6376 · DomainKeys Identified Mail (DKIM) Signatures", url: "https://www.rfc-editor.org/rfc/rfc6376"}
  - {title: "RFC 9989 · DMARC (DMARCbis, replaces RFC 7489)", url: "https://www.rfc-editor.org/rfc/rfc9989"}
  - {title: "RFC 8461 · SMTP MTA Strict Transport Security (MTA-STS)", url: "https://www.rfc-editor.org/rfc/rfc8461"}
  - {title: "Internet.nl · Email test", url: "https://internet.nl/"}
  - {title: "Microsoft Learn · How email authentication works in Microsoft 365", url: "https://learn.microsoft.com/en-us/defender-office-365/email-authentication-about"}
  - {title: "Microsoft Learn · Set up SPF for Microsoft 365", url: "https://learn.microsoft.com/en-us/defender-office-365/email-authentication-spf-configure"}
  - {title: "Microsoft Learn · Set up DKIM for Microsoft 365", url: "https://learn.microsoft.com/en-us/defender-office-365/email-authentication-dkim-configure"}
---

## The three records

![dmarc check diagram](../img/dmarc-check.svg)


| | SPF | DKIM | DMARC |
|---|---|---|---|
| Question it answers | Is this server allowed to send for this domain? | Was the message signed by the domain and not changed? | Does the visible From domain match an SPF or DKIM pass, and what to do if not? |
| Checks | Envelope sender (`MAIL FROM`) | `d=` domain of the signature | Header `From:` domain (alignment) |
| DNS record | TXT at `cyberlabx.lab` | TXT at `selector._domainkey.cyberlabx.lab` | TXT at `_dmarc.cyberlabx.lab` |

## Example records

```text extract
cyberlabx.lab.                 TXT  "v=spf1 mx include:spf.protection.outlook.com -all"
s1._domainkey.cyberlabx.lab.   TXT  "v=DKIM1; k=rsa; p=MIIBIjANBgkq...(public key)..."
_dmarc.cyberlabx.lab.          TXT  "v=DMARC1; p=reject; rua=mailto:dmarc-reports@cyberlabx.lab"
```

| SPF ending | Meaning |
|---|---|
| `-all` | Fail everything not listed (recommended once complete) |
| `~all` | Soft fail: accept but mark |
| `?all` / `+all` | Neutral / allow everyone: useless or dangerous |

| DMARC policy `p=` | Receiver does |
|---|---|
| `none` | Nothing, only sends reports: monitoring phase |
| `quarantine` | Puts failing mail in spam |
| `reject` | Refuses failing mail |

## Rollout plan

1. List **every service** that sends as your domain: mail server, Microsoft 365, newsletter tool, CRM, ticketing, printers, monitoring.
2. Publish **SPF** with all of them, end with `~all`, then `-all` when reports are clean.
3. Enable **DKIM** signing on each service that supports it.
4. Publish **DMARC `p=none`** with a `rua` address and read the aggregate reports for a few weeks.
5. Fix the senders that fail, then move to **`p=quarantine`**, then **`p=reject`**.
6. Protect domains that never send mail: `v=spf1 -all` and `v=DMARC1; p=reject`.

## Check

:::cards
## DNS
Resolve-DnsName cyberlabx.lab -Type TXT — SPF and other TXT
Resolve-DnsName _dmarc.cyberlabx.lab -Type TXT — DMARC policy
Resolve-DnsName s1._domainkey.cyberlabx.lab -Type TXT — DKIM key of selector s1
## In a received message
Authentication-Results — header line with spf=, dkim=, dmarc= results
:::

## Microsoft 365 / Exchange Online

Microsoft's guidance for domains that send through Microsoft 365:

- **SPF**: start with every known sender and `~all` (soft fail), find the forgotten ones (on-premises servers, SaaS, marketing tools), then move to `-all`, which is what Microsoft recommends. For Exchange Online the record contains `include:spf.protection.outlook.com`, for example `v=spf1 include:spf.protection.outlook.com -all`.
- **DKIM**: Microsoft 365 signs automatically only for the initial `*.onmicrosoft.com` domain. Each custom domain needs DKIM turned on, with two CNAME records (`selector1._domainkey` and `selector2._domainkey`); until then its mail has no DKIM signature that aligns for DMARC.
- **DMARC**: check that the From domain aligns with SPF or DKIM, set reporting first (`p=none` with `rua=`), then quarantine or reject.
- Microsoft's position: SPF, DKIM and DMARC work together; using only one or two gives weaker protection.

## Pitfalls

- SPF allows at most **10 DNS lookups** (`include`, `a`, `mx`, `redirect`…). Beyond that SPF returns an error. Flatten or remove unused includes.
- Only **one SPF record** per domain. Two TXT records starting with `v=spf1` = permanent error.
- Forwarding breaks SPF; DKIM usually survives. That is why DKIM matters for DMARC.
- DMARCbis (RFC 9989) replaced RFC 7489. Simple records like the example above stay valid; check the RFC before using less common tags.
- Online checkers: [Internet.nl](https://internet.nl/), [MXToolbox](https://mxtoolbox.com/).
