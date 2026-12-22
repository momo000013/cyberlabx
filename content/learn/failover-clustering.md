---
title: "Windows Failover Clustering"
summary: "How a Windows Server failover cluster works: nodes, quorum and witnesses, cluster networks, Cluster Shared Volumes, roles, validation and the PowerShell commands to run and troubleshoot a cluster."
tldr: "A failover cluster groups servers so a role (Hyper-V VMs, file server, SQL instance) moves to another node when one fails. Quorum decides which nodes keep running: always add a witness (disk, file share or cloud). Run Test-Cluster before building and after changes; read Get-ClusterLog when something failed over."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Failover Clustering in Windows Server", url: "https://learn.microsoft.com/en-us/windows-server/failover-clustering/failover-clustering-overview"}
  - {title: "Microsoft Learn · Understand cluster and pool quorum", url: "https://learn.microsoft.com/en-us/windows-server/storage/storage-spaces/quorum"}
  - {title: "Microsoft Learn · Deploy a cloud witness", url: "https://learn.microsoft.com/en-us/windows-server/failover-clustering/deploy-cloud-witness"}
  - {title: "Microsoft Learn · FailoverClusters PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/failoverclusters/"}
  - {title: "Microsoft Learn · Use Cluster Shared Volumes", url: "https://learn.microsoft.com/en-us/windows-server/failover-clustering/failover-cluster-csvs"}
---

![Failover cluster: nodes, shared storage and witness](../img/failover-cluster.svg)

## Building blocks

| Item | Role |
|---|---|
| Node | A Windows Server with the Failover Clustering feature |
| Cluster name object (CNO) | The cluster's computer account in AD |
| Role | What the cluster keeps running: VMs, file server, SQL Server FCI, generic service |
| Shared storage | SAN (iSCSI, FC), Storage Spaces Direct or SMB 3 shares |
| Cluster Shared Volume (CSV) | A volume all nodes read and write at the same time, used for VMs |
| Cluster network | Networks for cluster traffic, client traffic or both (*Role* 1, 3 or 0 for none) |
| Witness | An extra vote: disk, file share or cloud (Azure storage) |

## Quorum

- Each node has a vote, the witness has one. The cluster runs while more than half of the votes are present.
- **Dynamic quorum** adjusts votes when nodes leave cleanly, so the cluster can survive down to the last node in steps.
- With an even number of nodes always configure a witness. Microsoft recommends a witness in almost every case.
- File share witness: a share on a server outside the cluster. Cloud witness: a blob in an Azure storage account, good for stretched clusters.

## Commands

:::cards
## State
Get-Cluster | Format-List Name, Domain — the cluster
Get-ClusterNode — nodes and their state (Up, Down, Paused)
Get-ClusterGroup — roles, owner node and state
Get-ClusterResource | Where-Object State -ne Online — resources not online
Get-ClusterQuorum — quorum type and witness
Get-ClusterSharedVolume — CSVs and owner node
Get-ClusterNetwork | Format-Table Name, Role, Address, State — cluster networks
## Change
Suspend-ClusterNode -Name CLX-HV01 -Drain — empty a node before maintenance
Resume-ClusterNode -Name CLX-HV01 -Failback Immediate — bring it back
Move-ClusterGroup -Name "FS-Role" -Node CLX-HV02 — move a role
Set-ClusterQuorum -FileShareWitness \\CLX-FS01\Witness — set a file share witness
## Diagnose
Test-Cluster -Node CLX-HV01, CLX-HV02 — validation report (storage tests take disks offline)
Get-ClusterLog -Destination C:\Temp -TimeSpan 60 — cluster log of the last 60 minutes from every node
Get-WinEvent -LogName Microsoft-Windows-FailoverClustering/Operational -MaxEvents 50 — recent cluster events
:::

## Common events (System log, source FailoverClustering)

| Event | Meaning |
|---|---|
| 1135 | A node was removed from active membership (it stopped answering heartbeats) |
| 1177 | The cluster service shut down because quorum was lost |
| 1069 | A resource failed |
| 1205 | A role could not be brought fully online |
| 5120 | A CSV entered a paused state (storage connectivity) |

## Pitfalls

- Running `Test-Cluster` with storage tests on a production cluster takes the tested disks offline. Run storage tests only on disks you can take offline.
- Heartbeat over a single network makes a network glitch look like a node failure (1135). Use at least two cluster networks.
- Cluster-Aware Updating patches nodes one by one. Patching nodes by hand at the same time can drop the cluster.
- The CNO needs rights to create computer objects for roles (VCOs) in its OU.

## Related scripts and tools

- [Hyper-V basics](hyper-v.html) and [Hyper-V PowerShell](../commands/hyper-v-powershell.html).
- [SQL Server basics](sql-server-basics.html) for failover cluster instances and availability groups.
