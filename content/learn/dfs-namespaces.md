---
title: "DFS Namespaces and Replication"
summary: "DFS Namespaces give one path for shares spread over many servers; DFS Replication keeps folders in sync between servers. How they work, domain-based vs standalone namespaces, replication groups, backlog and the commands to manage both."
tldr: "DFS-N is a directory of links: users open \\\\cyberlabx.lab\\files and are sent to the right server. DFS-R copies changes between servers with remote differential compression. DFS-R is not a backup and does not lock files: two people editing the same file on two servers means one version loses."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · DFS Namespaces overview", url: "https://learn.microsoft.com/en-us/windows-server/storage/dfs-namespaces/dfs-overview"}
  - {title: "Microsoft Learn · DFS Replication overview", url: "https://learn.microsoft.com/en-us/windows-server/storage/dfs-replication/dfsr-overview"}
  - {title: "Microsoft Learn · DFSN PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/dfsn/"}
  - {title: "Microsoft Learn · DFSR PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/dfsr/"}
---

![DFS Namespace pointing to two replicated file servers](../img/dfs.svg)

## DFS Namespaces (DFS-N)

| Item | Meaning |
|---|---|
| Namespace | The path users see, for example `\\cyberlabx.lab\files` |
| Namespace server | Server that hosts the namespace root and answers referrals |
| Folder | A name inside the namespace, for example `\\cyberlabx.lab\files\Finance` |
| Folder target | The real share behind a folder, for example `\\CLX-FS01\Finance$` |
| Referral | The list of targets a client receives, ordered by site cost |

- **Domain-based** namespace: stored in AD, can have several namespace servers, the path does not contain a server name. Use this.
- **Standalone** namespace: stored on one server; the path contains its name.
- Clients go to a target in their own AD site first. With two targets for one folder, keep only one active for writing unless you accept the conflict risk.

## DFS Replication (DFS-R)

- A **replication group** is a set of servers; a **replicated folder** is synchronised between them.
- Only changed blocks travel (remote differential compression). Each member keeps a staging folder for outgoing and incoming files.
- Conflicts: last writer wins. The losing version goes to the `ConflictAndDeleted` folder.
- DFS-R also replicates SYSVOL on domain controllers (*Domain System Volume* group).

## Commands

:::cards
## Namespaces
Get-DfsnRoot -Domain cyberlabx.lab — namespaces of the domain
Get-DfsnFolder -Path "\\cyberlabx.lab\files\*" — folders of a namespace
Get-DfsnFolderTarget -Path "\\cyberlabx.lab\files\Finance" — targets and their state
Set-DfsnFolderTarget -Path "\\cyberlabx.lab\files\Finance" -TargetPath "\\CLX-FS02\Finance$" -State Offline — disable a target
dfsutil cache referral flush — on a client: forget cached referrals
## Replication
Get-DfsReplicationGroup — replication groups
Get-DfsrMember -GroupName "Files" — members of a group
Get-DfsrBacklog -GroupName "Files" -FolderName "Finance" -SourceComputerName CLX-FS01 -DestinationComputerName CLX-FS02 — files waiting to replicate
Get-DfsrState -ComputerName CLX-FS02 — what is replicating right now
Write-DfsrHealthReport -GroupName "Files" -ReferenceComputerName CLX-FS01 -Path C:\Temp — HTML health report
:::

## Good practice

- Size the staging quota at least as large as the 32 largest files in the replicated folder (Microsoft guidance for initial sync).
- Pre-seed large folders with robocopy (`/B /E /COPYALL /R:6 /W:5 /MT:64 /XD DfsrPrivate`) to speed up the initial sync.
- Keep the namespace and the share permissions separate: DFS-N does not change NTFS or share rights.
- Monitor the backlog. A backlog that keeps growing means replication stopped.

## Pitfalls

- DFS-R is not a backup: a deletion or a ransomware encryption replicates to every member.
- Do not replicate files that stay open (PST, databases, VHDX in use).
- Removing a member and adding it back starts a new initial sync. The data on that member is treated as non-authoritative.

## Related scripts and tools

- Script [Get-ClxSmbShareAudit](../scripts/get-clxsmbshareaudit.html): shares and their permissions on file servers.
- Script [Get-ClxNtfsPermissionReport](../scripts/get-clxntfspermissionreport.html): NTFS rights behind the targets.
- Script [Get-ClxDfsrHealth](../scripts/get-clxdfsrhealth.html): state, connections, backlog and stop events of every replication group.
- [AD replication problems](../troubleshoot/ad-replication.html): SYSVOL replication uses DFS-R too.
