---
title: "VM snapshots and backups"
summary: "Why snapshots are not backups, how to fix snapshot problems (growth, consolidation, failed deletes) on VMware and Hyper-V, and the 3-2-1 backup rule."
tldr: "A snapshot is a short-term rollback point that depends on the original disk - delete it within days. Backups are independent copies: keep 3 copies, on 2 media, 1 off-site, and at least one offline or immutable. Test restores."
verified: 2026-12-21
sources:
  - {title: "Broadcom TechDocs · VMware vSphere", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere.html"}
  - {title: "Microsoft Learn · Hyper-V PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/hyper-v/"}
  - {title: "CISA · #StopRansomware guide (offline backups)", url: "https://www.cisa.gov/stopransomware/ransomware-guide"}
---

## Before you start

- You need: Rights on the hypervisor and on the backup software.
- Good to know: Listing snapshots only reads; deleting or reverting changes the virtual machine. Reverting loses data written since the snapshot.

## Snapshot vs backup

| | Snapshot / checkpoint | Backup |
|---|---|---|
| Depends on the original disk | Yes | No |
| Survives a datastore loss | No | Yes, if stored elsewhere |
| Survives ransomware on the hypervisor | No | Yes, if offline / immutable |
| Good for | Rollback during a change (hours, days) | Recovery, long-term retention |

## Common snapshot problems

| Symptom | Cause | Fix |
|---|---|---|
| Datastore filling up | Old snapshot growing (delta disk) | Delete the snapshot out of hours |
| "Virtual machine disks consolidation is needed" (VMware) | Leftover delta files after a failed delete, often by backup software | Snapshot > Consolidate, then fix the backup job |
| VM slow | Long snapshot chain | Delete / consolidate snapshots |
| Hyper-V `.avhdx` files remain | Checkpoint merge pending or failed | Shut down the VM to let the merge finish; check the event log |

## Commands

:::cards
## VMware (PowerCLI)
Get-VM | Get-Snapshot | Select-Object VM, Name, Created, SizeGB — all snapshots
Get-VM | Where-Object { $_.ExtensionData.Runtime.ConsolidationNeeded } — consolidation needed
## Hyper-V
Get-VM | Get-VMSnapshot | Select-Object VMName, Name, CreationTime — all checkpoints
Get-VM | Select-Object Name, @{n='DiskPaths';e={(Get-VMHardDiskDrive -VMName $_.Name).Path}} — find VMs still running on .avhdx
:::

## Backup rules that save you

- **3-2-1**: three copies, two media types, one off-site. Add **one offline or immutable copy**: ransomware groups delete reachable backups first.
- Backup server and storage **not joined** to the production domain, with separate credentials and MFA.
- **Test restores** regularly: a full VM, a single file, a database.
- Monitor backup jobs: a silent failure for weeks is the classic surprise.

Related: [old snapshots script](../scripts/get-clxoldsnapshots.html) · [SQL Server backup and restore](sql-backup-restore.html)
