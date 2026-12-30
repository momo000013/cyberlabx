---
title: "Active Directory hardening"
summary: "The AD hardening measures with the best return: tiered admin model, LAPS, Protected Users, removing legacy protocols, signing, krbtgt hygiene, and how to audit the result."
tldr: "Most domain takeovers abuse weak admin practices, not exotic flaws. Separate and protect admin accounts (tiering, Protected Users, no admin logons on PCs), unique local admin passwords (LAPS), kill SMBv1/NTLMv1/LLMNR, enforce SMB and LDAP signing, and measure progress with PingCastle or Purple Knight."
verified: 2026-12-21
attack: [T1003.006, T1558.001, T1550.002, T1078.002]
sources:
  - {title: "Microsoft Learn · Best practices for securing Active Directory", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/best-practices-for-securing-active-directory"}
  - {title: "Microsoft Learn · Windows LAPS overview", url: "https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview"}
  - {title: "Microsoft Learn · Protected Users security group", url: "https://learn.microsoft.com/en-us/windows-server/security/credentials-protection-and-management/protected-users-security-group"}
  - {title: "Microsoft Learn · Detect, enable and disable SMBv1", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/troubleshoot/detect-enable-and-disable-smbv1-v2-v3"}
  - {title: "ANSSI · Active Directory security", url: "https://cyber.gouv.fr/publications"}
  - {title: "PingCastle", url: "https://www.pingcastle.com/"}
---

## Before you start

- You need: A domain account to read; Domain Admin or delegated rights to change settings.
- Good to know: The checks only read. Apply changes one at a time, test them and keep a way back: some block old systems or applications.

## Priority list

| # | Measure | Why |
|---|---|---|
| 1 | **Separate admin accounts**, never used for mail or browsing | Phishing a user must not give domain admin |
| 2 | **Tiering**: Domain Admins log on only to DCs and admin workstations | Stops credential theft from PCs and servers |
| 3 | Admins in **Protected Users** | No NTLM, no RC4, no credential caching, short TGT |
| 4 | **Windows LAPS** for local admin passwords | One stolen local password no longer opens every machine |
| 5 | Empty **Domain Admins** for daily work, use delegation | Fewer accounts that can take the domain |
| 6 | Disable **SMBv1**, **NTLMv1**, **LLMNR**, **NetBIOS over TCP/IP** | Removes relay and poisoning attacks |
| 7 | Require **SMB signing** and **LDAP signing / channel binding** | Blocks NTLM relay to SMB and LDAP |
| 8 | Service accounts as **gMSA**, long random passwords otherwise | Defeats Kerberoasting |
| 9 | Reset **krbtgt** regularly (twice, with replication in between) | Limits forged ticket lifetime |
| 10 | **Audit policy** + log forwarding from DCs | You cannot defend what you do not see |

## Check the current state

:::cards
## Quick checks
Get-SmbServerConfiguration | Select-Object EnableSMB1Protocol, RequireSecuritySignature — SMBv1 and signing on a server
Get-ADGroupMember "Protected Users" — who is protected
Get-ADUser krbtgt -Properties PasswordLastSet — when krbtgt was last reset
Get-ADDefaultDomainPasswordPolicy — domain password policy
## Assessment tools
PingCastle.exe --healthcheck — scored report with fixes
Get-ADUser -Filter 'ServicePrincipalName -like "*"' -Properties ServicePrincipalName — Kerberoastable accounts
:::

```powershell run
Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
```

Disables the SMBv1 server on this machine. Check old devices (copiers, NAS) first: some still need SMBv1.

## Our scripts

- [Privileged group members](../scripts/get-clxprivilegedgroupmembers.html)
- [Account hygiene (no pre-auth, SPN, never-expiring passwords)](../scripts/get-clxadaccounthygiene.html)
- [Inactive accounts](../scripts/get-clxinactiveadusers.html)
- [Local administrators](../scripts/get-clxlocaladmins.html)

## Pitfalls

- Adding service accounts or computer accounts to **Protected Users** breaks them. Users only, test first.
- **Enforcing LDAP signing** at once can break old applications. Enable logging (event 2887/2889 on DCs) to find them first.
- Never reset krbtgt twice in a row without waiting for replication: you break authentication across the domain.
