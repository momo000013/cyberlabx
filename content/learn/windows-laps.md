---
title: "Windows LAPS in practice"
summary: "Windows LAPS: how it rotates the local administrator password, backup to Active Directory or Microsoft Entra ID, encryption, password history, the PowerShell module and how to read a password safely."
tldr: "Windows LAPS is built into current Windows and Windows Server. It sets a random password on one local admin account per machine, rotates it on a schedule and stores it in AD (optionally encrypted) or in Entra ID. Extend the schema once, give the computers permission to write, set the policy by GPO or Intune, then read passwords with Get-LapsADPassword."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · What is Windows LAPS?", url: "https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview"}
  - {title: "Microsoft Learn · Get started with Windows LAPS and Windows Server Active Directory", url: "https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-scenarios-windows-server-active-directory"}
  - {title: "Microsoft Learn · Configure policy settings for Windows LAPS", url: "https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-management-policy-settings"}
  - {title: "Microsoft Learn · LAPS PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/laps/"}
  - {title: "Microsoft Learn · Windows LAPS migration from legacy LAPS", url: "https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-scenarios-migration"}
---

## How it works

![Windows LAPS flow](../img/windows-laps.svg)

- The device itself creates the password, sets it on the managed account and writes it to the directory. Nothing is pushed from a server.
- Processing runs every hour, and the password changes when it reaches its age limit, when an admin forces it, or after it was used (post-authentication actions).
- One directory per device: Active Directory or Microsoft Entra ID.

## Windows LAPS vs legacy LAPS

| Item | Legacy Microsoft LAPS | Windows LAPS |
|---|---|---|
| Install | MSI and a client-side extension | Built into Windows (April 2023 updates and later) |
| Storage | AD only, cleartext attribute protected by ACL | AD or Entra ID; AD can encrypt the password |
| DSRM password of DCs | No | Yes |
| Password history | No | Yes (encrypted AD mode) |
| PowerShell | AdmPwd.PS | LAPS module (`Get-LapsADPassword` ...) |

Both can run side by side during a migration, but never manage the same account with both.

## Set it up (Active Directory)

:::cards
## Prepare AD (once)
Update-LapsADSchema — add the Windows LAPS attributes to the schema (Schema Admins)
Set-LapsADComputerSelfPermission -Identity "OU=Servers,DC=cyberlabx,DC=lab" — let the computers in this OU write their password
Set-LapsADReadPasswordPermission -Identity "OU=Servers,DC=cyberlabx,DC=lab" -AllowedPrincipals "cyberlabx\GRP-CLX-LAPS-Readers" — who may read
Find-LapsADExtendedRights -Identity "OU=Servers,DC=cyberlabx,DC=lab" — who has read rights today
## Use
Get-LapsADPassword -Identity CLX-FS01 -AsPlainText — show the current password
Get-LapsADPassword -Identity CLX-FS01 -IncludeHistory — previous passwords (encrypted mode)
Reset-LapsPassword — on the device: rotate now
Set-LapsADPasswordExpirationTime -Identity CLX-FS01 — from AD: rotate at next processing
Invoke-LapsPolicyProcessing — on the device: apply the policy now
:::

Policy: Group Policy *Computer Configuration > Administrative Templates > System > LAPS*, or Intune *Endpoint security > Account protection*. Set at least the backup directory, the password age, the complexity and length, and the account name if you do not manage the built-in Administrator.

## Good settings

| Setting | Suggestion |
|---|---|
| Backup directory | Active Directory or Entra ID, depending on where the device is joined |
| Password encryption (AD) | On. It needs the domain functional level 2016 |
| Encryption principal | A dedicated group, not Domain Admins |
| Password age | 30 days or less for servers |
| Post-authentication actions | Reset the password and log off the account after a grace period |
| Managed account | A dedicated local admin, with the built-in Administrator disabled |

## Pitfalls

- If the computer cannot reach a DC when the password should rotate, it keeps the old one and tries again at the next cycle.
- Reading permission on an OU applies to every computer below it. Audit it with `Find-LapsADExtendedRights`.
- Restoring a VM from an old backup brings back an old local password. The password history (encrypted mode) helps here.
- The Windows LAPS event log is *Applications and Services Logs > Microsoft > Windows > LAPS > Operational*.

## Related scripts and tools

- Script [Get-ClxLapsReport](../scripts/get-clxlapsreport.html): which computers are covered by Windows LAPS or legacy LAPS, and which passwords are overdue.
- Script [Get-ClxServerBaseline](../scripts/get-clxserverbaseline.html): checks the local admin accounts on servers.
- [Active Directory hardening](../harden/ad-hardening.html) and [AD tiering](ad-tiering.html).
