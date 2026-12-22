---
title: "Entra Connect Sync and Cloud Sync"
summary: "How on-premises Active Directory is synchronised to Microsoft Entra ID: Entra Connect Sync vs Cloud Sync, password hash sync, pass-through authentication and federation, the sync cycle and the commands to check it."
tldr: "Entra Connect Sync is a server you install and run; Cloud Sync is a light agent driven from the cloud. Both copy users, groups and contacts to Entra ID. Password hash sync is the simplest sign-in method and keeps working if on-premises is down. The sync runs every 30 minutes; Start-ADSyncSyncCycle forces it."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · What is Microsoft Entra Connect?", url: "https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/whatis-azure-ad-connect"}
  - {title: "Microsoft Learn · What is Microsoft Entra Cloud Sync?", url: "https://learn.microsoft.com/en-us/entra/identity/hybrid/cloud-sync/what-is-cloud-sync"}
  - {title: "Microsoft Learn · Choose the right authentication method", url: "https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/choose-ad-authn"}
  - {title: "Microsoft Learn · Microsoft Entra Connect Sync: Scheduler", url: "https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-sync-feature-scheduler"}
  - {title: "Microsoft Learn · Password hash synchronization", url: "https://learn.microsoft.com/en-us/entra/identity/hybrid/connect/how-to-connect-password-hash-synchronization"}
---

## The picture

![AD synchronised to Microsoft Entra ID](../img/entra-sync.svg)

## Connect Sync or Cloud Sync

| Item | Entra Connect Sync | Entra Cloud Sync |
|---|---|---|
| What you install | A full sync server (with its SQL database) | Lightweight provisioning agents |
| Configuration | On the server (wizard, Synchronization Service Manager) | In the Entra admin center |
| High availability | Staging server you switch to by hand | Several agents active at once |
| Disconnected forests | Needs network line of sight | Each forest gets its own agent |
| Exchange hybrid writeback | Yes | Yes (check current feature list) |
| Pass-through authentication, federation | Yes | No (password hash sync only for sign-in) |

Microsoft keeps adding features to Cloud Sync; read the comparison page before choosing.

## Sign-in methods

| Method | Where the password is checked | When on-prem is down |
|---|---|---|
| Password hash sync (PHS) | In Entra ID, against a hash of the hash | Users still sign in |
| Pass-through authentication (PTA) | On a DC, through agents | Sign-in fails |
| Federation (AD FS) | On your AD FS farm | Sign-in fails |

PHS is the method Microsoft recommends as a minimum, also as a backup for PTA or federation, and it enables leaked credential detection.

## Commands (Connect Sync server)

:::cards
## Scheduler
Import-Module ADSync — the sync module, on the Connect server
Get-ADSyncScheduler — interval, next run, staging mode, whether a sync is running
Start-ADSyncSyncCycle -PolicyType Delta — sync changes now
Start-ADSyncSyncCycle -PolicyType Initial — full sync (after rule or OU filter changes)
Set-ADSyncScheduler -SyncCycleEnabled $false — pause sync during maintenance
## Status
Get-ADSyncConnectorRunStatus — is a connector running now?
Get-ADSyncConnector | Select-Object Name, Type — connectors (AD and Entra)
Get-ADSyncAADCompanyFeature — password hash sync and other features enabled
:::

The default cycle runs every 30 minutes. Errors show in the Synchronization Service Manager (*Operations* tab) and in the Entra admin center under *Microsoft Entra Connect > Connect Health*.

## Pitfalls

- The source anchor (`ms-DS-ConsistencyGuid` by default) links an AD object to its cloud object. Deleting and recreating a user in AD creates a new cloud user.
- Filtering out an OU deletes its objects in Entra ID at the next sync. The sync has an accidental delete threshold (500 by default): do not raise it to make a warning go away.
- Keep the Connect server at Tier 0: whoever controls it can change identities in both directories.
- Keep the Connect version supported. Old versions stop working when Microsoft retires them.

## Related scripts and tools

- [Microsoft Graph PowerShell](../commands/microsoft-graph-powershell.html) to query the cloud side.
- [Identity and access management](iam.html) and [Single sign-on](sso.html).
