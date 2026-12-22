---
title: "Kerberos errors"
summary: "Troubleshoot Kerberos in Active Directory: klist, setspn, time sync, the KDC error codes in events 4768, 4769 and 4771, duplicate SPNs and access by IP that falls back to NTLM."
tldr: "Kerberos needs three things: the right time (5 minutes skew by default), a name that resolves to the right host, and exactly one account holding the SPN. Read the failure code in the DC security log, then check time, DNS and SPNs in that order."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Kerberos authentication troubleshooting guidance", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/windows-security/kerberos-authentication-troubleshooting-guidance"}
  - {title: "Microsoft Learn · Event 4771: Kerberos pre-authentication failed", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4771"}
  - {title: "Microsoft Learn · Event 4768: A Kerberos authentication ticket (TGT) was requested", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-4768"}
  - {title: "Microsoft Learn · setspn", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc731241(v=ws.11)"}
  - {title: "Microsoft Learn · klist", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/klist"}
  - {title: "RFC 4120 · The Kerberos Network Authentication Service (V5)", url: "https://www.rfc-editor.org/rfc/rfc4120"}
---

## Before you start

- You need: a session on the client that fails, and read access to the Security log of the domain controllers.
- Good to know: `klist purge` deletes your cached tickets. The next access asks for new ones; nothing else changes.

## Commands

:::cards
## Tickets
klist — tickets of the current logon session
klist tgt — details of the TGT
klist purge — delete the cached tickets, get new ones at next access
klist -li 0x3e7 purge — purge the computer account tickets (elevated)
klist get HTTP/web01.cyberlabx.lab — ask for a service ticket now, shows the error if it fails
## SPNs
setspn -L CLX-SQL01 — SPNs on an account
setspn -Q MSSQLSvc/clx-sql01.cyberlabx.lab:1433 — which account holds this SPN
setspn -X — duplicate SPNs in the forest
setspn -S HTTP/web01.cyberlabx.lab cyberlabx\svc-web — add an SPN after checking for duplicates
## Time
w32tm /query /status — time source and last sync
w32tm /stripchart /computer:CLX-DC01 /samples:5 /dataonly — offset against a DC
w32tm /query /source — where this machine takes its time
:::

## Read the failure code

Failures show in the **Security log of the DC** that handled the request: event **4768** (TGT), **4769** (service ticket), **4771** (pre-authentication failed). The *Failure Code* field is a Kerberos error number.

| Code | Name | What it means |
|---|---|---|
| 0x6 | KDC_ERR_C_PRINCIPAL_UNKNOWN | User name not found |
| 0x7 | KDC_ERR_S_PRINCIPAL_UNKNOWN | No account holds the requested SPN |
| 0xE | KDC_ERR_ETYPE_NOTSUPP | No common encryption type (for example an account that only allows DES or RC4) |
| 0x12 | KDC_ERR_CLIENT_REVOKED | Account disabled, expired or locked out |
| 0x17 | KDC_ERR_KEY_EXPIRED | Password expired |
| 0x18 | KDC_ERR_PREAUTH_FAILED | Wrong password |
| 0x25 | KRB_AP_ERR_SKEW | Clock difference larger than allowed |
| 0x29 | KRB_AP_ERR_MODIFIED | The ticket could not be decrypted by the server: SPN on the wrong account, or DNS points to another host |

On the client, the System log shows **Security-Kerberos event 4** for KRB_AP_ERR_MODIFIED, with the name of the server involved.

## Common causes

| Symptom | Cause | Fix |
|---|---|---|
| Works by IP, fails by name (or the reverse) | Access by IP uses NTLM, not Kerberos | Use the DNS name. Kerberos by IP needs an IP SPN and a client setting |
| 0x29 / event 4 after a server rebuild | Old DNS record or two hosts with the same IP | Fix DNS, then `klist purge` |
| SQL or web app falls back to NTLM | SPN missing, or registered on the computer instead of the service account | `setspn -Q`, then register it on the account that runs the service |
| 0x7 for a CNAME alias | SPN registered for the real host name only | Add the SPN for the alias |
| 0x25 on one site | The site's DC or the host has a wrong time source | DCs sync from the PDC emulator; the PDC syncs from a reliable source |
| Delegation fails (double hop) | No delegation configured | Use resource-based constrained delegation on the back-end account |

## Pitfalls

- Group membership is in the ticket. After adding a user to a group, the change applies only to new tickets: sign out and in, or `klist purge`.
- Duplicate SPNs make Kerberos fail at random, depending on which DC answers. Run `setspn -X` after any manual change.
- The default maximum skew is 5 minutes (domain Kerberos policy). Raising it hides the real problem.

## Related scripts and tools

- Script [Get-ClxAdSpnInventory](../scripts/get-clxadspninventory.html): all SPNs and the accounts that hold them.
- Script [Get-ClxNtlmUsage](../scripts/get-clxntlmusage.html): where NTLM is still used instead of Kerberos.
- [Kerberos and NTLM](../learn/kerberos-ntlm.html): how the exchange works.
