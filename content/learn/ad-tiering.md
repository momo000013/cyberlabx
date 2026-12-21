---
title: "AD tiering (Tier 0 / 1 / 2)"
summary: "The Active Directory tier model: what goes in Tier 0, 1 and 2, the rules that stop credential theft from climbing tiers, PAWs, the GPO deny rights that enforce it, and how it fits Microsoft's Enterprise Access Model."
tldr: "Put everything that can control AD in Tier 0 (DCs, AD CS, Entra Connect, ADFS and the tools that manage them), servers and their apps in Tier 1, user PCs in Tier 2. An admin account works in one tier only and never types its password on a lower-tier machine. Enforce it with deny-logon rights by GPO, Protected Users and PAWs."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Tier model for Active Directory Domain Services", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/tier-model"}
  - {title: "Microsoft · Active Directory Tier Model deployment guide (GitHub)", url: "https://microsoft.github.io/ActiveDirectoryTierModel/"}
  - {title: "Microsoft Learn · Enterprise access model", url: "https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-access-model"}
  - {title: "Microsoft Learn · Privileged access devices (PAW)", url: "https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-devices"}
  - {title: "Microsoft Tech Community · Protecting Tier 0 the modern way", url: "https://techcommunity.microsoft.com/blog/coreinfrastructureandsecurityblog/protecting-tier-0-the-modern-way/4052851"}
  - {title: "ANSSI · Recommandations pour l'administration sécurisée des SI reposant sur AD", url: "https://cyber.gouv.fr/publications/recommandations-pour-ladministration-securisee-des-si-reposant-sur-ad"}
  - {title: "Microsoft Learn · Protected Users security group", url: "https://learn.microsoft.com/en-us/windows-server/security/credentials-protection-and-management/protected-users-security-group"}
---

## Why tiers

Attackers rarely break AD itself. They take one PC, wait for an admin to log on, steal the credential from memory (Mimikatz, LSASS dump), then use it on the next machine, up to a domain controller. Tiering cuts this chain: **a credential that can control a tier is only ever used on machines of that tier**.

## What goes where

| Tier | Contains | Admin accounts (example) |
|---|---|---|
| **Tier 0**: identity control plane | Domain controllers, AD CS (PKI), Entra Connect, AD FS, Entra application proxy, and **anything that can control them**: their backup, monitoring, patching, hypervisor, antivirus/EDR consoles. Built-in groups such as Domain Admins, Enterprise Admins, Backup Operators, Server Operators | `t0-clx.admin` in `GRP-CLX-T0-Admins` |
| **Tier 1**: servers and applications | Member servers, Exchange, SQL Server, SharePoint, business applications, the tools that manage those servers | `t1-clx.admin` in `GRP-CLX-T1-Admins` |
| **Tier 2**: user devices | Workstations, laptops, phones, helpdesk and desktop support | `t2-clx.admin` in `GRP-CLX-T2-Helpdesk` |

The trap is the "Tier 0 equivalent": if the backup server or the vCenter that hosts the DCs is managed like any other server, an attacker who owns it owns the domain. It belongs in Tier 0.

## The rules

1. **One account, one tier.** An admin has separate accounts per tier, plus a normal account for mail and the web. Service accounts never span tiers.
2. **Never type a higher-tier credential on a lower-tier machine.** No Domain Admin logon on a file server, no server admin logon on a PC. RDP, `runas` and a service running as that account all count.
3. **Connect from a machine of the same tier.** Tier 0 is administered from a Tier 0 PAW (privileged access workstation) or a Tier 0 jump server. A jump server takes the tier of the highest credential used on it.
4. **Keep Tier 0 small.** A handful of people with Domain Admins rights, no service account in Domain Admins, no business application on a DC.
5. **Least privilege inside each tier.** Delegate (OU permissions, JEA) instead of adding everyone to the top group.

## Enforce it: deny logon rights by GPO

Create one GPO per tier boundary. Example: the GPO linked to the **Tier 1 servers** OU and the **Tier 2 workstations** OU denies Tier 0 accounts. Path: *Computer Configuration › Policies › Windows Settings › Security Settings › Local Policies › User Rights Assignment*:

| User right | Add |
|---|---|
| Deny access to this computer from the network | `GRP-CLX-T0-Admins` |
| Deny log on as a batch job | `GRP-CLX-T0-Admins` |
| Deny log on as a service | `GRP-CLX-T0-Admins` |
| Deny log on locally | `GRP-CLX-T0-Admins` |
| Deny log on through Remote Desktop Services | `GRP-CLX-T0-Admins` |

Do the same on Tier 2 workstations for `GRP-CLX-T1-Admins`. Test on a pilot OU first: a wrong group in "Deny access from the network" can block every connection to a server.

## Add these protections

- **Protected Users** for Tier 0 and Tier 1 admin accounts: no NTLM, no cached credentials, no unconstrained delegation, Kerberos tickets limited to 4 hours. Test first: it breaks service accounts and some legacy apps, so put people in it, not service accounts.
- **"Account is sensitive and cannot be delegated"** on every admin account.
- **Windows LAPS** on every server and workstation, so the local Administrator password is different everywhere.
- **Authentication policies and silos** (Windows Server 2012 R2 functional level and later) to restrict where Tier 0 accounts can obtain Kerberos tickets, a stronger version of the deny rights.

## Check where you stand

```powershell run
# Who is in the Tier 0 groups, nested membership included
.\Get-ClxPrivilegedGroupMembers.ps1

# Admin accounts that are Kerberoastable, delegated or without pre-auth
.\Get-ClxAdSpnInventory.ps1

# Where has a Tier 0 account logged on recently? Run against Tier 1 servers: any hit is a tier violation
.\Get-ClxLogonEvents.ps1 -ComputerName (Get-Content .\tier1-servers.txt) -Hours 168 -OutFile C:\Reports\t1-logons.csv
Import-Csv C:\Reports\t1-logons.csv | Where-Object User -like '*\t0-*'
```

PingCastle and BloodHound show the attack paths that remain, for example a helpdesk group that can reset a Tier 0 password.

## Tier model and Enterprise Access Model

Microsoft now describes privileged access with the **Enterprise Access Model**, which extends the tiers to cloud and hybrid: Tier 0 becomes the *control plane* (on-premises AD and Entra ID together), Tier 1 splits into *management plane* and *data/workload plane*, and Tier 2 becomes *user and app access*. For an on-premises or hybrid AD, the AD DS tier model above remains the part you implement first, and Microsoft publishes a deployment guide and scripts for it (see Sources).
