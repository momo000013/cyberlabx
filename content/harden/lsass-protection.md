---
title: "Protect LSASS: LSA protection and its limits"
summary: "Turn on LSA protection (RunAsPPL) safely: audit plug-ins first, choose with or without UEFI lock, verify with event 12, and understand why it must be combined with Credential Guard, patching and fewer local admins."
tldr: "Audit plug-ins with events 3065 and 3066, enable RunAsPPL, reboot, then confirm event 12 from WinInit. It raises the cost of credential theft but it is not a wall: researchers have bypassed it with old signed DLLs."
verified: 2026-12-24
attack: [T1003.001]
sources:
  - {title: "SCRT blog · Ghost in the PPL Part 1: BYOVDLL (Clément Labro, 9 Aug 2024)", url: "https://blog.scrt.ch/2024/08/09/ghost-in-the-ppl-part-1-byovdll/"}
  - {title: "Microsoft Learn · Configure added LSA protection", url: "https://learn.microsoft.com/en-us/windows-server/security/credentials-protection-and-management/configuring-additional-lsa-protection"}
  - {title: "Microsoft Learn · Credential Guard", url: "https://learn.microsoft.com/en-us/windows/security/identity-protection/credential-guard/configure"}
---

## What it does

LSASS is the Windows process that checks logons, and it keeps credentials in memory. With **LSA protection**, it runs as a protected process: ordinary processes, even elevated ones, can no longer read its memory, and it only loads plug-ins that carry a Microsoft signature.

## Where it is already on

It is enabled by default on Windows 11 22H2 and later when all of these are true:

- new installation, not an upgrade
- joined to AD, Entra ID or both
- hardware able to run memory integrity (HVCI)

Everywhere else, including upgraded machines and servers, check it and turn it on.

## Roll it out

1. **Audit.** On Windows 11 22H2 and later, audit mode is on by default. On older systems, set `AuditLevel` to 8 (REG_DWORD) under `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\LSASS.exe` and restart.
2. **Read events 3065 and 3066** in `Microsoft-Windows-CodeIntegrity/Operational`. They name the plug-ins that would be refused: smart card drivers, cryptographic modules, password filters.
3. **Update or remove** those plug-ins.
4. **Enable** on a pilot group, restart, verify, then extend.

| `RunAsPPL` value | Effect |
|---|---|
| 1 | On, with a UEFI lock when Secure Boot is active: removing the registry value no longer turns it off |
| 2 | On, without UEFI lock. Only enforced on Windows 11 22H2 and later |
| 0 or absent | Off, unless enabled by default as above |

Key: `HKLM\SYSTEM\CurrentControlSet\Control\Lsa`. On Windows 11 22H2 and later there is also a policy: `Computer Configuration\Administrative Templates\System\Local Security Authority`, **Configures LSASS to run as a protected process**.

## Commands

:::cards
## Read the state
Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\Lsa -Name RunAsPPL -ErrorAction SilentlyContinue — configured value
Get-WinEvent -FilterHashtable @{LogName='System'; ProviderName='Microsoft-Windows-Wininit'; Id=12} -MaxEvents 1 — LSASS started as a protected process, level 4
## Find incompatible plug-ins
Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-CodeIntegrity/Operational'; Id=3065,3066} -MaxEvents 50 — audit: would be refused
Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-CodeIntegrity/Operational'; Id=3033,3063} -MaxEvents 50 — protection on: was refused
## Enable (changes the system, restart needed)
Set-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\Lsa -Name RunAsPPL -Value 1 -Type DWord — on, with UEFI lock if Secure Boot is active
:::

## Its limits

SCRT's work shows why this is one layer among others:

- **Old signed DLLs.** An outdated Microsoft DLL with a known flaw still has a valid signature, so the protected process accepts it. An administrator can bring one along and exploit it.
- **A crowded process.** LSASS hosts several services, and a flaw in one of them is a way in.
- **A long race.** Microsoft closed an earlier bypass in July 2022, and other methods followed.

All of this requires administrator rights on the machine. So combine it with:

| Layer | What it adds |
|---|---|
| Credential Guard | Keeps NTLM hashes and Kerberos tickets outside LSASS, isolated by virtualization |
| Monthly updates | Removes the known flaws of the services in LSASS |
| Few local admins, Windows LAPS | Fewer people and stolen accounts that can start the attack |
| AD tiering | No domain admin credentials on ordinary machines |
| Sysmon event 10 | Shows processes that open `lsass.exe` |

## Pitfalls

- Value 1 with Secure Boot is written into the firmware. To go back you need Microsoft's opt-out tool, so start with a pilot.
- A password filter or smart card module that is not signed by Microsoft stops loading: logons that rely on it fail.
- Audit events are not produced while Smart App Control is on.

## Related scripts and tools

- Script [Get-ClxLapsReport](../scripts/get-clxlapsreport.html) and [Get-ClxLocalAdmins](../scripts/get-clxlocaladmins.html).
- [Defender attack surface reduction rules](attack-surface-reduction.html), [Sysmon: deploy and tune](sysmon.html), [AD tiering](../learn/ad-tiering.html).

## Credit

The section on limits is based on research published on the [SCRT blog](https://blog.scrt.ch/2024/08/09/ghost-in-the-ppl-part-1-byovdll/) by Clément Labro (three-part series "Ghost in the PPL"). Read the original for the technical details.
