---
title: "Kerberos and NTLM"
summary: "How Kerberos tickets work step by step, why NTLM is being retired, and the commands and events to troubleshoot authentication in Active Directory."
tldr: "Kerberos: the client gets a TGT from the KDC, then a service ticket per service, and never sends its password. NTLM is the old challenge-response fallback; Microsoft deprecated all NTLM versions and removed NTLMv1 in Windows Server 2025. Kerberos needs DNS, correct SPNs and clocks within 5 minutes."
verified: 2026-12-21
sources:
  - {title: "RFC 4120 · The Kerberos Network Authentication Service (V5)", url: "https://www.rfc-editor.org/rfc/rfc4120"}
  - {title: "Microsoft Learn · Kerberos authentication overview", url: "https://learn.microsoft.com/en-us/windows-server/security/kerberos/kerberos-authentication-overview"}
  - {title: "Microsoft Learn · Features removed or no longer developed in Windows Server 2025", url: "https://learn.microsoft.com/windows-server/get-started/removed-deprecated-features-windows-server-2025"}
  - {title: "Microsoft Learn · klist", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/klist"}
  - {title: "Microsoft Learn · setspn", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc731241(v=ws.11)"}
---

## Kerberos step by step

![kerberos diagram](../img/kerberos.svg)


1. **AS-REQ / AS-REP**: at logon the client proves it knows the password (pre-authentication, encrypted timestamp) and receives a **TGT** from the KDC (the DC). The TGT is encrypted with the `krbtgt` account key.
2. **TGS-REQ / TGS-REP**: to reach a service (e.g. `cifs/CLX-SRV01`), the client shows its TGT and receives a **service ticket**, encrypted with the service account's key.
3. **AP-REQ**: the client presents the service ticket to the server, which decrypts it with its own key. No call to the DC is needed.

| Item | Default (AD) |
|---|---|
| TGT lifetime | 10 hours, renewable up to 7 days |
| Maximum clock skew | 5 minutes |
| Ports | TCP/UDP 88, password change 464 |

The service is identified by its **SPN** (Service Principal Name). A missing or duplicate SPN makes Kerberos fail and Windows falls back to NTLM.

## NTLM in one paragraph

The server sends a random **challenge**, the client answers with a value computed from the password hash, and the server (or the DC) checks it. No mutual authentication, no delegation control, vulnerable to relay and pass-the-hash. Microsoft lists LANMAN and all NTLM versions as deprecated, and **NTLMv1 is removed** from Windows Server 2025 and Windows 11 24H2. Start by auditing where NTLM is still used.

## Commands

:::cards
## Tickets
klist — tickets of the current logon session
klist purge — delete them (new ones are requested at next access)
klist get cifs/CLX-SRV01.cyberlabx.lab — request a specific service ticket
## SPNs
setspn -L CLX-SQL01 — SPNs of an account or computer
setspn -Q MSSQLSvc/* — find SPNs by pattern
setspn -X — find duplicate SPNs
## Time
w32tm /query /status — time source and offset
w32tm /stripchart /computer:CLX-DC01 /samples:5 /dataonly — offset with a DC
:::

## Events to know

| Event | Meaning |
|---|---|
| 4768 | TGT requested (on the DC) |
| 4769 | Service ticket requested; encryption type 0x17 = RC4 |
| 4771 | Kerberos pre-authentication failed (bad password) |
| 4776 | NTLM authentication checked by the DC |

## Pitfalls

- "Access denied" after a server rename or alias: the SPN is missing for the new name.
- Users in the **Protected Users** group cannot use NTLM or RC4: test before adding admins.
- After a compromise, reset the **krbtgt** password **twice** (with replication time in between) to invalidate forged tickets.

Related: [Windows Event IDs](../harden/event-ids.html) · [Attack then detect](../harden/attack-detect.html)
