---
title: "Group Policy"
summary: "How GPOs are applied (LSDOU order, inheritance, enforcement, security filtering), refresh timing and the commands to check what really applied."
tldr: "GPOs apply in the order Local, Site, Domain, OU (child OU last wins). Computer settings apply at boot, user settings at logon, then every 90 minutes (plus up to 30 random). Check results with gpresult /h, never guess."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Group Policy overview", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/hh831791(v=ws.11)"}
  - {title: "Microsoft Learn · gpresult", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/gpresult"}
  - {title: "Microsoft Learn · gpupdate", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/gpupdate"}
  - {title: "Microsoft Learn · GroupPolicy PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/grouppolicy/"}
---

## Processing order: LSDOU

1. **L**ocal policy of the computer
2. **S**ite GPOs
3. **D**omain GPOs
4. **O**U GPOs, from the top OU down to the OU of the object

When two GPOs set the same setting, the **last one applied wins** (the closest OU).

| Option | Effect |
|---|---|
| Enforced (on a link) | The GPO wins even against child OUs, and cannot be blocked |
| Block inheritance (on an OU) | Ignores GPOs from parents, except Enforced ones |
| Security filtering | Only the listed users/computers/groups (need Read + Apply) |
| WMI filter | Apply only if a WMI query is true (OS version, laptop…) |
| Loopback processing | User settings come from the computer's OU (RDS, kiosks) |

## Refresh timing

| Target | When |
|---|---|
| Computer settings | At startup, then background refresh |
| User settings | At logon, then background refresh |
| Background refresh (members) | Every 90 minutes, with a random offset up to 30 minutes |
| Domain controllers | Every 5 minutes |

Some settings (software installation, folder redirection) apply only at startup or logon, never in background.

## Commands

:::cards
## Check what applied
gpresult /h C:\Temp\gp.html — full HTML report for current user and computer
gpresult /r /scope computer — computer GPOs, quick text
gpresult /s CLX-WS01 /user cyberlabx\clx.user /h C:\Temp\gp.html — remote, for a given user
## Force
gpupdate /force — re-apply all settings now
Invoke-GPUpdate -Computer CLX-WS01 -Force — remote refresh (PowerShell)
## Manage (GroupPolicy module)
Get-GPO -All | Sort-Object ModificationTime -Descending | Select-Object -First 10 DisplayName, ModificationTime — last changed GPOs
Backup-GPO -All -Path C:\GPOBackup — back up every GPO
Get-GPResultantSetOfPolicy -ReportType Html -Path C:\Temp\rsop.html — RSoP report
:::

## Pitfalls

- Editing the **Default Domain Policy** for everything makes troubleshooting hard. Keep it for password and account policies; create dedicated GPOs.
- A GPO linked but with **security filtering removed for Authenticated Users** may fail to read: computers need Read on the GPO.
- **Back up GPOs** before big changes, and use a change log.
- Group Policy Preferences passwords (cpassword) are readable by every user. Never store passwords in GPP; use [Windows LAPS](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview) for local admin passwords.
