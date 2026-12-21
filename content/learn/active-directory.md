---
title: "Active Directory structure"
summary: "Forests, domains, OUs, sites, domain controllers, FSMO roles, replication and the commands to check the health of AD."
tldr: "A forest is the security boundary; domains hold users and computers; OUs organise them for delegation and GPOs; sites map AD to the physical network. Every DC holds a writable copy, five FSMO roles are unique. Check health with dcdiag and repadmin."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Active Directory Domain Services overview", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/get-started/virtual-dc/active-directory-domain-services-overview"}
  - {title: "Microsoft Learn · FSMO roles", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/fsmo-roles"}
  - {title: "Microsoft Learn · repadmin", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc770963(v=ws.11)"}
  - {title: "Microsoft Learn · dcdiag", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/dcdiag"}
---

## The building blocks

| Object | What it is |
|---|---|
| Forest | Top container and **security boundary**. Shares one schema and one global catalog |
| Tree / domain | A naming and replication boundary (`cyberlabx.lab`). Holds users, groups, computers |
| Organizational Unit (OU) | Folder inside a domain, used to **delegate** admin rights and **link GPOs** |
| Site | One or more IP subnets with good connectivity. Controls replication and which DC clients use |
| Domain controller (DC) | Server holding a copy of the AD database (`NTDS.dit`) and answering logons |
| Global catalog (GC) | DC that also holds a partial copy of every domain in the forest (ports 3268/3269) |
| RODC | Read-only DC for branch sites with weak physical security |

## FSMO roles

Most changes can be made on any DC (multi-master). Five operations need a single owner:

| Role | Scope | Does |
|---|---|---|
| Schema Master | Forest | Schema changes |
| Domain Naming Master | Forest | Adding / removing domains |
| RID Master | Domain | Hands out pools of relative IDs to DCs, for new objects |
| PDC Emulator | Domain | Time source of the domain, urgent password changes, lockouts, GPO editing by default |
| Infrastructure Master | Domain | Updates cross-domain references |

## Check health

:::cards
## Roles and DCs
netdom query fsmo — who holds the 5 roles
Get-ADDomainController -Filter * | Select-Object Name, Site, IsGlobalCatalog, OperatingSystem — all DCs
nltest /dsgetdc:cyberlabx.lab — which DC this client uses
## Replication
repadmin /replsummary — replication errors per DC
repadmin /showrepl — detail per partner
repadmin /syncall /AdeP — force replication of all partitions
## Health
dcdiag /v /c /e — full diagnostic of all DCs (long)
dcdiag /test:dns — DNS health for AD
w32tm /query /status — time sync (Kerberos needs it)
:::

## Good practices

- At least **two DCs** per domain, ideally on different hosts and sites.
- The **PDC Emulator** syncs time from a reliable external source; all other DCs follow the domain hierarchy.
- Back up the **System State** of at least one DC per domain and test a restore in the lab.
- Do not install other roles (file server, apps, Exchange) on DCs.
- Never restore a DC from an old VM snapshot: it causes USN rollback. Use a proper backup.

Related: [Kerberos and NTLM](kerberos-ntlm.html) · [Group Policy](group-policy.html) · [AD hardening](../harden/ad-hardening.html) · [inactive users script](../scripts/get-clxinactiveadusers.html)
