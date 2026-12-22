---
title: "GPO not applying"
summary: "Why a Group Policy does not apply and how to prove it: gpresult, the GroupPolicy event log, link and filter checks, security filtering, WMI filters, loopback and SYSVOL."
tldr: "Run gpresult /h on the affected machine. It tells you whether the GPO was applied, filtered out (and why) or never seen. Most cases are a link on the wrong OU, security filtering without Read for the computer, a WMI filter that returns false, or user settings in a GPO linked to a computer OU."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · gpresult", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/gpresult"}
  - {title: "Microsoft Learn · gpupdate", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/gpupdate"}
  - {title: "Microsoft Learn · Applying Group Policy troubleshooting guidance", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/group-policy/applying-group-policy-troubleshooting-guidance"}
  - {title: "Microsoft Learn · GroupPolicy PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/grouppolicy/"}
  - {title: "Microsoft Learn · Loopback processing of Group Policy", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/group-policy/loopback-processing-of-group-policy"}
---

## Before you start

- You need: a session on the affected machine (as the affected user for user settings), and the GPMC or the GroupPolicy module for the server side.
- Good to know: `gpresult` only reads. `gpupdate /force` reapplies every policy and may ask for a logoff or restart.

## Step 1: what did the machine apply?

:::cards
## On the client
gpresult /r — short summary: applied and filtered GPOs
gpresult /scope computer /r — computer part only (run elevated)
gpresult /h C:\Temp\gp.html /f — full HTML report, open it in a browser
gpupdate /force — reapply all settings now
gpupdate /target:computer /force — computer settings only
## From the server
Get-GPResultantSetOfPolicy -Computer CLX-PC01 -User cyberlabx\jdoe -ReportType Html -Path C:\Temp\rsop.html — remote RSoP report
Invoke-GPUpdate -Computer CLX-PC01 -Force — remote refresh (needs the remote scheduled task rules in the firewall)
Get-GPInheritance -Target "OU=Workstations,DC=cyberlabx,DC=lab" — linked and inherited GPOs, in order
:::

In the HTML report look at **Denied GPOs**: the reason column says *Empty*, *Disabled*, *Security filtering*, *WMI filter* or *Not applied (unknown reason)*.

## Step 2: the GroupPolicy event log

Event Viewer > Applications and Services Logs > Microsoft > Windows > GroupPolicy > Operational.

| Event | Meaning |
|---|---|
| 4000 / 8000 | Start / end of computer processing (8001 for user) |
| 5016 / 5017 | Each client-side extension finished, with its duration |
| 7016 / 7017 | An extension failed |
| 1058 | The client could not read `gpt.ini` from SYSVOL |
| 1129 | No network connection to a domain controller |
| 1030 | Group Policy processing failed |

## Step 3: common causes

| Symptom in the report | Cause | Fix |
|---|---|---|
| GPO not listed at all | Not linked on the OU of the object, or the link is disabled | Link it on the right OU; check `Get-GPInheritance` |
| Denied: Security filtering | Removed *Authenticated Users* and the computer cannot read the GPO | Keep **Read** for *Domain Computers* or *Authenticated Users*; give **Apply** only to the target group |
| Denied: WMI filter | The query returns false on this machine | Test it locally: `Get-CimInstance -Query "<the query>"` |
| User settings ignored | The GPO is linked to a computer OU | Link it to the user OU, or use loopback |
| Loopback set but nothing changes | Loopback is a computer setting | Set it in a GPO that applies to the computer |
| New group membership ignored | Kerberos ticket still has the old groups | Restart (computer) or sign out and in (user), or `klist -li 0x3e7 purge` for the computer |
| Works on one site, not another | SYSVOL not replicated to that DC | See [AD replication problems](ad-replication.html), SYSVOL part |
| Software install, drive maps or folder redirection need two logons | Fast logon optimisation | Enable *Always wait for the network at computer startup and logon* |
| Group Policy Preferences item skipped | Item-level targeting excludes this machine | Check the targeting rules on the item |

## Order and precedence

Local, then site, then domain, then OU (parent to child). The last one applied wins. **Enforced** on a link beats a lower OU; **Block inheritance** on an OU stops parents except enforced links.

## Pitfalls

- A setting changed by hand on the machine comes back at the next refresh (every 90 minutes with a random offset of up to 30 minutes on members, 5 minutes on DCs).
- Some policies only apply at startup or logon, `gpupdate` cannot apply them live.
- *Not applied (unknown reason)* often means the GPO version in AD and in SYSVOL differ. Check replication.

## Related scripts and tools

- Script [Get-ClxGpoLinks](../scripts/get-clxgpolinks.html): every GPO with its links, enforced and disabled state.
- Script [Get-ClxSlowLogons](../scripts/get-clxslowlogons.html): reads the GroupPolicy events to find slow processing.
- [Group Policy](../learn/group-policy.html): how processing works.
