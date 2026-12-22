---
title: "Attack then detect (purple team)"
summary: "Common Active Directory and Windows attack techniques mapped to MITRE ATT&CK, with how each one shows up in the logs and how to prevent it."
tldr: "Purple team = run a known technique in a lab, check that your logs and SIEM catch it, fix the gap, repeat. Start with what real attackers use most - password spraying, Kerberoasting, LLMNR poisoning, new admins, services and scheduled tasks, log clearing."
verified: 2026-12-21
sources:
  - {title: "MITRE ATT&CK · Enterprise matrix", url: "https://attack.mitre.org/"}
  - {title: "MITRE ATT&CK · T1110.003 Password Spraying", url: "https://attack.mitre.org/techniques/T1110/003/"}
  - {title: "MITRE ATT&CK · T1558.003 Kerberoasting", url: "https://attack.mitre.org/techniques/T1558/003/"}
  - {title: "MITRE ATT&CK · T1558.004 AS-REP Roasting", url: "https://attack.mitre.org/techniques/T1558/004/"}
  - {title: "MITRE ATT&CK · T1557.001 LLMNR/NBT-NS Poisoning", url: "https://attack.mitre.org/techniques/T1557/001/"}
  - {title: "MITRE ATT&CK · T1003.006 DCSync", url: "https://attack.mitre.org/techniques/T1003/006/"}
  - {title: "Atomic Red Team", url: "https://github.com/redcanaryco/atomic-red-team"}
  - {title: "Microsoft Learn · Appendix L, Events to Monitor", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/appendix-l--events-to-monitor"}
---

## Before you start

- You need: A lab you own, or written authorisation for the exact systems tested.
- Good to know: Running a technique changes the target and triggers alerts. Never run it on production without approval.

<div class="callout warn"><b>Lab only.</b> Run attack techniques only on systems you own or are explicitly authorised to test.</div>

## The purple team loop

![purple loop diagram](../img/purple-loop.svg)


1. **Pick** a technique from ATT&CK that matters to you (look at what attackers use against your sector).
2. **Run** it in the lab with a safe test (Atomic Red Team, Caldera, or the real tool).
3. **Check** what the logs and the SIEM saw. Nothing? That is the finding.
4. **Fix**: add the log source, write or tune the rule, or block the technique.
5. **Re-run** and record the result (VECTR is made for this).

## Technique map

| Technique (ATT&CK) | What the attacker does | How it shows up | Prevent |
|---|---|---|---|
| Password spraying (T1110.003) | One common password tried on many accounts | Many 4625 or 4771 across accounts from one source, few per account | MFA, banned password list, lockout + smart alerting |
| Kerberoasting (T1558.003) | Requests service tickets for accounts with an SPN, cracks them offline | Burst of 4769 from one user, encryption type 0x17 (RC4) | Long random passwords or gMSA for service accounts, disable RC4 |
| AS-REP roasting (T1558.004) | Gets crackable data for accounts without Kerberos pre-auth | 4768 with pre-auth type 0 | Never disable pre-authentication ([hygiene script](../scripts/get-clxadaccounthygiene.html)) |
| LLMNR/NBT-NS poisoning (T1557.001) | Answers broadcast name lookups to capture hashes (Responder) | Hard to see on hosts; network IDS, honeypot names | Disable LLMNR and NetBIOS by GPO, enforce SMB signing |
| DCSync (T1003.006) | Asks a DC to replicate password hashes | 4662 on the domain object with replication rights, from a non-DC | Remove replication rights from everyone but DCs; review with BloodHound |
| New admin (T1098) | Adds an account to Domain Admins or local Administrators | 4728 / 4732 / 4756 | Tiered admin model, alert on every change to privileged groups |
| New service (T1543.003) | Installs a service for persistence or execution (PsExec) | 7045 / 4697 | Application control, alert on unknown services |
| Scheduled task (T1053.005) | Creates a task for persistence | 4698 | Alert on tasks created outside change windows |
| PowerShell (T1059.001) | Runs encoded or downloaded scripts | 4104 script blocks, 4688 with `-enc` | Script block logging, Constrained Language Mode, AMSI |
| Log clearing (T1070.001) | Wipes the Security log | 1102, 104 | Forward logs off the host in real time |

Details of every event ID: [Windows Event IDs that matter](event-ids.html).

## Run a test (lab)

```powershell extract
# Atomic Red Team: install the execution framework (lab machine only)
Install-Module -Name invoke-atomicredteam -Scope CurrentUser
Import-Module invoke-atomicredteam
# Show what test T1053.005 #1 would do, without running it
Invoke-AtomicTest T1053.005 -TestNumbers 1 -ShowDetails
```

Then run the test, check the SIEM, and clean up with `-Cleanup`.

## Tools

| Purpose | Tools |
|---|---|
| Plan and map | [MITRE ATT&CK](https://attack.mitre.org/), [ATT&CK Navigator](https://mitre-attack.github.io/attack-navigator/), [D3FEND](https://d3fend.mitre.org/) |
| Emulate | [Atomic Red Team](https://github.com/redcanaryco/atomic-red-team), [MITRE Caldera](https://caldera.mitre.org/) |
| Find AD attack paths | [BloodHound CE](https://github.com/SpecterOps/BloodHound), [PingCastle](https://www.pingcastle.com/) |
| Detect | [Sigma rules](https://github.com/SigmaHQ/sigma), [Sysmon](https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon), [Hayabusa](https://github.com/Yamato-Security/hayabusa), [Chainsaw](https://github.com/WithSecureLabs/chainsaw) |
| Track results | [VECTR](https://vectr.io/) |

More in the [Toolbox](../tools/toolbox.html), filtered by blue, red and purple team.
