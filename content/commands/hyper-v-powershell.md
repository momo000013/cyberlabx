---
title: "Hyper-V PowerShell"
summary: "The Hyper-V PowerShell commands an admin uses every day: VMs, power, checkpoints, virtual switches, disks, networking, live migration, replica and reporting."
tldr: "Everything in Hyper-V Manager has a PowerShell command in the Hyper-V module, and many things only exist there. Run an elevated PowerShell on the host or use -ComputerName. Get- commands only read; Stop-VM -TurnOff, Remove-VM and Remove-VMSnapshot change or delete."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Hyper-V PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/hyper-v/"}
  - {title: "Microsoft Learn · Hyper-V on Windows Server", url: "https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/hyper-v-overview"}
  - {title: "Microsoft Learn · Choose between standard or production checkpoints", url: "https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/manage/choose-between-standard-or-production-checkpoints-in-hyper-v"}
  - {title: "Microsoft Learn · Set up Hyper-V Replica", url: "https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/manage/set-up-hyper-v-replica"}
---

## Before you start

- You need: an elevated PowerShell on a Hyper-V host, or RSAT Hyper-V tools and `-ComputerName CLX-HV01` on the commands.
- Good to know: `Get-` commands only read. Commands that stop, remove or merge are marked in the notes.

## Commands

:::cards
## Look
Get-VM | Format-Table Name, State, CPUUsage, MemoryAssigned, Uptime, Version — VMs on this host
Get-VM -ComputerName CLX-HV01, CLX-HV02 — VMs on several hosts
Get-VMHost | Format-List LogicalProcessorCount, MemoryCapacity, VirtualMachinePath, VirtualHardDiskPath — host settings
Get-VM CLX-APP01 | Get-VMHardDiskDrive | Get-VHD | Select-Object Path, VhdType, FileSize, Size — disks and real size
Get-VM CLX-APP01 | Get-VMNetworkAdapter | Select-Object Name, SwitchName, IPAddresses, MacAddress — NICs and IPs
Get-VMIntegrationService -VMName CLX-APP01 — integration services state
## Power
Start-VM -Name CLX-APP01 — start
Stop-VM -Name CLX-APP01 — clean shutdown through the guest
Stop-VM -Name CLX-APP01 -TurnOff — hard power off (data loss possible)
Save-VM -Name CLX-APP01 — save state to disk
Restart-VM -Name CLX-APP01 -Force — restart
## Create
New-VM -Name CLX-APP02 -Generation 2 -MemoryStartupBytes 4GB -NewVHDPath D:\VMs\CLX-APP02.vhdx -NewVHDSizeBytes 80GB -SwitchName "vSwitch-LAN" — new generation 2 VM
Set-VMProcessor -VMName CLX-APP02 -Count 4 — vCPUs
Set-VMMemory -VMName CLX-APP02 -DynamicMemoryEnabled $true -MinimumBytes 2GB -MaximumBytes 8GB — dynamic memory
Set-VMFirmware -VMName CLX-APP02 -EnableSecureBoot On -SecureBootTemplate MicrosoftWindows — Secure Boot
Set-VMKeyProtector -VMName CLX-APP02 -NewLocalKeyProtector; Enable-VMTPM -VMName CLX-APP02 — virtual TPM
## Checkpoints
Get-VMSnapshot -VMName CLX-APP01 — checkpoints and their age
Checkpoint-VM -Name CLX-APP01 -SnapshotName "before-update" — create
Restore-VMSnapshot -VMName CLX-APP01 -Name "before-update" -Confirm:$false — go back (current state lost)
Remove-VMSnapshot -VMName CLX-APP01 -Name "before-update" — delete and merge the AVHDX
Set-VM -Name CLX-APP01 -CheckpointType Production — VSS-based checkpoints (default)
## Disks
Resize-VHD -Path D:\VMs\CLX-APP01.vhdx -SizeBytes 120GB — grow a disk (then extend the volume in the guest)
Optimize-VHD -Path D:\VMs\old.vhdx -Mode Full — compact a dynamic disk (VM off)
Test-VHD -Path D:\VMs\CLX-APP01.vhdx — check a disk file
## Switches and network
Get-VMSwitch — virtual switches
New-VMSwitch -Name "vSwitch-LAN" -NetAdapterName "Ethernet 2" -AllowManagementOS $true — external switch
Set-VMNetworkAdapterVlan -VMName CLX-APP01 -Access -VlanId 20 — VLAN on a VM NIC
## Move and replicate
Move-VM -Name CLX-APP01 -DestinationHost CLX-HV02 — live migration (outside a cluster)
Move-VMStorage -VMName CLX-APP01 -DestinationStoragePath E:\VMs\CLX-APP01 — move the files, VM running
Get-VMReplication — replica state of all VMs
Measure-VMReplication -VMName CLX-APP01 — replica health and last sync
:::

## Report all VMs of a host

```powershell run
Get-VM | Select-Object Name, State, Generation, ProcessorCount,
    @{n='MemoryGB'; e={[math]::Round($_.MemoryAssigned/1GB,1)}},
    @{n='Checkpoints'; e={(Get-VMSnapshot -VM $_).Count}},
    @{n='DiskGB'; e={[math]::Round(((Get-VMHardDiskDrive -VM $_ | Get-VHD).FileSize | Measure-Object -Sum).Sum/1GB,1)}} |
  Format-Table -AutoSize
```

## Pitfalls

- An old checkpoint keeps an AVHDX growing. Delete checkpoints after the change is validated; Hyper-V merges the files.
- Never delete an AVHDX file by hand: the VM loses every change since the checkpoint.
- In a cluster, use the FailoverClusters commands (`Move-ClusterVirtualMachineRole`) instead of `Move-VM`.
- `Optimize-VHD` needs the disk detached or mounted read-only.

## Related scripts and tools

- Script [Get-ClxHyperVReport](../scripts/get-clxhypervreport.html): hosts, VMs, old checkpoints, disks and replica health in one CSV.
- [Hyper-V basics](../learn/hyper-v.html) and [Windows Failover Clustering](../learn/failover-clustering.html).
- [VM snapshots and backups](../troubleshoot/vm-snapshots-backups.html).
