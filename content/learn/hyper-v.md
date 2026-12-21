---
title: "Hyper-V basics"
summary: "Hyper-V hosts, generation 1 vs 2 VMs, virtual switches, checkpoints, live migration and replica, with the PowerShell commands to manage them."
tldr: "Hyper-V is the hypervisor built into Windows Server and Windows Pro. Use generation 2 VMs, external/internal/private virtual switches, production checkpoints for short rollbacks, Live Migration in a cluster, and Hyper-V Replica for disaster recovery."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Hyper-V on Windows Server", url: "https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/hyper-v-overview"}
  - {title: "Microsoft Learn · Hyper-V PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/hyper-v/"}
  - {title: "Microsoft Learn · Should I create a generation 1 or 2 VM?", url: "https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/plan/should-i-create-a-generation-1-or-2-virtual-machine-in-hyper-v"}
---

## Key concepts

| Item | Notes |
|---|---|
| Generation 1 VM | BIOS, legacy hardware. Only for old guest OS |
| Generation 2 VM | UEFI, Secure Boot, vTPM. Use for all current systems |
| External switch | VMs reach the physical network |
| Internal switch | VMs and the host only |
| Private switch | VMs only |
| Checkpoint (standard) | Saves memory state too: lab use |
| Checkpoint (production) | Uses VSS inside the guest: application-consistent, the default |
| Live Migration | Moves a running VM between hosts |
| Hyper-V Replica | Asynchronous copy of a VM to another host for disaster recovery |

## Commands (Hyper-V module)

:::cards
## VMs
Get-VM | Select-Object Name, State, CPUUsage, MemoryAssigned, Uptime — overview
Start-VM CLX-SRV01 — start
Stop-VM CLX-SRV01 — clean shutdown through integration services
Get-VMNetworkAdapter -VMName CLX-SRV01 — adapters, switch, IP
## Checkpoints
Checkpoint-VM -Name CLX-SRV01 -SnapshotName "before-update" — create
Get-VM | Get-VMSnapshot | Select-Object VMName, Name, CreationTime — list all
Remove-VMSnapshot -VMName CLX-SRV01 -Name "before-update" — delete (merges disks)
## Host
Get-VMHost | Select-Object Name, LogicalProcessorCount, MemoryCapacity — host resources
Get-VMSwitch — virtual switches
Get-VMReplication — replica status
:::

## Create a VM

```powershell extract
New-VM -Name CLX-SRV02 -Generation 2 -MemoryStartupBytes 4GB `
       -NewVHDPath D:\VMs\CLX-SRV02.vhdx -NewVHDSizeBytes 80GB -SwitchName LAN
Set-VMProcessor CLX-SRV02 -Count 2
Add-VMDvdDrive CLX-SRV02 -Path D:\ISO\server.iso
Set-VMFirmware CLX-SRV02 -FirstBootDevice (Get-VMDvdDrive CLX-SRV02)
```

## Pitfalls

- Old checkpoints make disks grow and slow the VM. Delete them after the change.
- Time sync from the host plus domain time can conflict on DCs: on virtual DCs, follow Microsoft guidance for the time sync integration service.
- Keep the Hyper-V host minimal (Server Core if possible), patched, and on a management network.
