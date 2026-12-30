---
title: "Windows Event IDs that matter"
summary: "The Security, System, PowerShell and Sysmon events every blue team should collect, what they mean, and how to query them."
tldr: "Collect logons (4624/4625), Kerberos (4768/4769/4771), account and group changes (4720, 4728, 4732, 4756), new services and tasks (7045, 4698), process creation (4688 or Sysmon 1), PowerShell script blocks (4104) and log clearing (1102). Without the right audit policy, most of these are never written."
verified: 2026-12-21
attack: [T1110.003, T1558.003, T1543.003, T1053.005, T1685.005]
sources:
  - {title: "Microsoft Learn · Appendix L, Events to Monitor", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/appendix-l--events-to-monitor"}
  - {title: "Microsoft Learn · Advanced security audit policy settings", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/advanced-security-audit-policy-settings"}
  - {title: "Microsoft Learn · about_Logging_Windows (PowerShell)", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logging_windows"}
  - {title: "Microsoft Learn · Sysmon", url: "https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon"}
  - {title: "Microsoft Learn · Get-WinEvent", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent"}
---

## Before you start

- You need: Rights to read the Security log (administrator or Event Log Readers).
- Good to know: Queries only read. An event appears only if its audit policy is enabled; changing the policy changes what the system records.

## Logons and authentication (Security log)

| ID | Event | Watch for |
|---|---|---|
| 4624 | Logon success | Logon type 10 (RDP) or 3 (network) from unusual sources |
| 4625 | Logon failure | Many failures on many accounts = password spraying |
| 4648 | Logon with explicit credentials | `runas`, lateral movement |
| 4672 | Special privileges assigned | Admin logons, track who and where |
| 4740 | Account locked out | Brute force, or a stale password on a service |
| 4768 | Kerberos TGT requested (DC) | Failures, unusual encryption types |
| 4769 | Kerberos service ticket requested (DC) | Many tickets with RC4 (0x17) = Kerberoasting |
| 4771 | Kerberos pre-authentication failed (DC) | Spraying against Kerberos |
| 4776 | NTLM credential validation (DC) | NTLM use you want to retire |

**Logon types in 4624/4625:** 2 interactive, 3 network, 4 batch, 5 service, 7 unlock, 8 network clear text, 9 new credentials, 10 remote interactive (RDP), 11 cached.

## Accounts and groups (Security log)

| ID | Event |
|---|---|
| 4720 | User account created |
| 4722 / 4725 | Account enabled / disabled |
| 4724 | Password reset attempt by an admin |
| 4726 | Account deleted |
| 4728 / 4729 | Member added / removed, global security group (Domain Admins…) |
| 4732 / 4733 | Member added / removed, local security group (Administrators…) |
| 4756 / 4757 | Member added / removed, universal security group (Enterprise Admins…) |
| 4767 | Account unlocked |

## Persistence and tampering

| ID | Log | Event |
|---|---|---|
| 7045 | System | New service installed |
| 4697 | Security | New service installed (needs auditing) |
| 4698 | Security | Scheduled task created |
| 4719 | Security | Audit policy changed |
| 5447 | Security | Windows Filtering Platform filter changed (noisy): see [EDR blinding](edr-wfp-tampering.html) |
| 1102 | Security | **Security log cleared**: always investigate |
| 104 | System | Another event log cleared |

## Execution

| ID | Log | Event |
|---|---|---|
| 4688 | Security | Process created (enable "include command line" by GPO) |
| 4104 | Microsoft-Windows-PowerShell/Operational | PowerShell script block logged |
| 1 | Sysmon | Process created, with hashes and parent process |
| 3 | Sysmon | Network connection |
| 11 | Sysmon | File created |
| 22 | Sysmon | DNS query |

## Query them

:::cards
## PowerShell
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=(Get-Date).AddHours(-24)} — failed logons, last 24 h
Get-WinEvent -FilterHashtable @{LogName='System'; Id=7045} -MaxEvents 20 — last new services
Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-PowerShell/Operational'; Id=4104} -MaxEvents 50 — PowerShell script blocks
## Audit policy
auditpol /get /category:* — current audit settings
auditpol /get /subcategory:"Logon" — one subcategory
## Command line
wevtutil qe Security /q:"*[System[(EventID=1102)]]" /f:text /c:5 — log cleared events
:::

```powershell run
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=4625; StartTime=(Get-Date).AddHours(-24)} |
  ForEach-Object { $_.Properties[5].Value } | Group-Object | Sort-Object Count -Descending | Select-Object -First 10 Count, Name
```

Counts failed logons per target account name over the last 24 hours (property 5 of event 4625 is TargetUserName).

## Pitfalls

- Default Windows auditing misses a lot. Deploy an **advanced audit policy** by GPO (Microsoft security baselines are a good start).
- The default Security log size (20 MB on many systems) holds only hours on a busy DC. Increase it and **forward events** to a SIEM.
- Enable **PowerShell script block logging** and **command line in 4688**: attackers live in PowerShell and cmd.

## Check yourself

:::quiz
? You see hundreds of event 4625, one or two per account, on many accounts. What is it most likely?
* A user who forgot a password
+ Password spraying
* A Windows update
> One or two tries per account stay under the lockout limit. Look for one source address that touches many accounts.
? Many 4769 events with encryption type 0x17 come from one user in a minute. What do you suspect?
+ Kerberoasting
* A normal logon
* A full disk
> 0x17 is RC4. The attacker asks for many service tickets, then tries to crack the service account passwords offline.
? Which event must you always investigate, even alone?
* 4624
* 4672
+ 1102
> 1102 means that the Security log was cleared. It is rare in normal work.
:::
