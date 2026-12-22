---
title: "VMware PowerCLI"
summary: "Install and connect PowerCLI, then the commands for inventory, VMs, snapshots, hosts, datastores, networks and reporting."
tldr: "Install-Module VMware.PowerCLI, Connect-VIServer to vCenter, then Get-VM, Get-VMHost, Get-Datastore, Get-Snapshot and friends. Pipe to Select-Object and Export-Csv for reports. Ask for credentials at run time, never store them in scripts."
verified: 2026-12-21
sources:
  - {title: "Broadcom Developer · VMware PowerCLI", url: "https://developer.broadcom.com/powercli"}
  - {title: "PowerShell Gallery · VMware.PowerCLI", url: "https://www.powershellgallery.com/packages/VMware.PowerCLI"}
---

## Before you start

- You need: PowerShell with the VCF PowerCLI or VMware PowerCLI module and a vCenter or ESXi account with the needed role.
- Good to know: `Get-` commands only read; power, snapshot and `Set-` commands change virtual machines.

## Install and connect

```powershell run
Install-Module VMware.PowerCLI -Scope CurrentUser
Set-PowerCLIConfiguration -Scope User -ParticipateInCEIP $false -Confirm:$false
Connect-VIServer -Server CLX-VC01.cyberlabx.lab
```

If vCenter uses a self-signed certificate in a lab: `Set-PowerCLIConfiguration -InvalidCertificateAction Warn -Scope User`. In production, install a trusted certificate instead.

:::cards
## Inventory
Get-VM | Select-Object Name, PowerState, NumCpu, MemoryGB, VMHost | Sort-Object Name — all VMs
Get-VMHost | Select-Object Name, ConnectionState, PowerState, Version, Build — hosts
Get-Cluster | Select-Object Name, HAEnabled, DrsEnabled — clusters
Get-Datastore | Select-Object Name, FreeSpaceGB, CapacityGB | Sort-Object FreeSpaceGB — datastores
## VM operations
Start-VM CLX-SRV01 — power on
Shutdown-VMGuest CLX-SRV01 -Confirm:$false — clean shutdown (VMware Tools)
Move-VM CLX-SRV01 -Destination CLX-ESX02.cyberlabx.lab — vMotion
Get-VM CLX-SRV01 | Get-NetworkAdapter — network adapters
## Snapshots
New-Snapshot -VM CLX-SRV01 -Name "before-update" — create
Get-VM | Get-Snapshot | Select-Object VM, Name, Created, SizeGB — list all
Get-Snapshot -VM CLX-SRV01 -Name "before-update" | Remove-Snapshot -Confirm:$false — delete one
## Health
Get-VM | Where-Object { $_.ExtensionData.Runtime.ConsolidationNeeded } — VMs needing disk consolidation
Get-VM | Where-Object { $_.Guest.ToolsVersionStatus -ne 'guestToolsCurrent' } | Select-Object Name — VMware Tools not current
:::

## Report to CSV

```powershell extract
Get-VM | Select-Object Name, PowerState, NumCpu, MemoryGB,
    @{n='ProvisionedGB';e={[math]::Round($_.ProvisionedSpaceGB,1)}},
    @{n='Host';e={$_.VMHost.Name}} |
  Export-Csv C:\Reports\vm-inventory.csv -NoTypeInformation
```

## Pitfalls

- Always `Disconnect-VIServer` at the end of scripts, especially scheduled ones.
- `Remove-Snapshot` on a large, old snapshot can take a long time and load the datastore: do it out of hours.
- Test bulk changes on one VM first; PowerCLI does exactly what you ask, on every object in the pipeline.

Related: [old snapshots script](../scripts/get-clxoldsnapshots.html) · [VMware ESXi and vCenter](../learn/vmware-esxi-vcenter.html)
