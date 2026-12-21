---
title: "VMware ESXi and vCenter"
summary: "ESXi hosts, vCenter, clusters (HA, DRS, vMotion), networking and storage basics, plus the esxcli and PowerCLI commands an admin uses."
tldr: "ESXi is the hypervisor on each host; vCenter manages many hosts as clusters. HA restarts VMs after a host failure, DRS balances load, vMotion moves running VMs. Keep management interfaces on an isolated network: ESXi and vCenter are prime ransomware targets."
verified: 2026-12-21
sources:
  - {title: "Broadcom TechDocs · VMware vSphere", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere.html"}
  - {title: "Broadcom Developer · VMware PowerCLI", url: "https://developer.broadcom.com/powercli"}
  - {title: "Broadcom · VMware security advisories", url: "https://support.broadcom.com/web/ecx/security-advisory"}
---

## Components

| Component | Role |
|---|---|
| ESXi | Bare-metal hypervisor installed on each physical host |
| vCenter Server | Central management: inventory, clusters, permissions, templates |
| Cluster | Group of hosts sharing storage and networks |
| Datastore | Storage for VM files: VMFS (block), NFS, vSAN |
| vSwitch | Standard switch (per host) or Distributed switch (managed by vCenter) |
| Port group | VLAN and policy for VM network adapters |
| VMkernel adapter | Host traffic: management, vMotion, storage, vSAN |

## Cluster features

| Feature | Does |
|---|---|
| vMotion | Moves a running VM to another host without downtime |
| Storage vMotion | Moves VM disks to another datastore while running |
| HA | Restarts VMs on other hosts after a host failure |
| DRS | Places and balances VMs across hosts automatically |
| Snapshots | Point-in-time state for short-term rollback, **not a backup** |

## Commands

:::cards
## ESXi shell (SSH, enable temporarily)
esxcli system version get — ESXi version and build
esxcli network ip interface ipv4 get — VMkernel IP addresses
esxcli network vswitch standard list — standard vSwitches
esxcli storage filesystem list — datastores and free space
vim-cmd vmsvc/getallvms — VMs registered on this host
## PowerCLI
Connect-VIServer CLX-VC01.cyberlabx.lab — connect (asks for credentials)
Get-VMHost | Select-Object Name, ConnectionState, Version, Build — hosts
Get-VM | Where-Object PowerState -eq PoweredOn | Measure-Object — running VMs
Get-Datastore | Select-Object Name, FreeSpaceGB, CapacityGB — free space
Get-VM | Get-Snapshot | Select-Object VM, Name, Created, SizeGB — all snapshots
:::

## Security essentials

- Put ESXi and vCenter management on a **dedicated management VLAN**, reachable only from admin workstations or a jump host.
- Keep **SSH and the ESXi Shell disabled**; enable them only for maintenance.
- Enable **lockdown mode** on hosts managed by vCenter.
- Do not join ESXi to AD with broad admin groups: attackers have abused "ESX Admins" style groups.
- Patch quickly using the [Broadcom security advisories](https://support.broadcom.com/web/ecx/security-advisory).
- Keep **offline or immutable backups**: ransomware groups encrypt datastores directly.

Related: [old snapshots script](../scripts/get-clxoldsnapshots.html)
