---
title: "vSphere networking"
summary: "Standard and distributed switches, port groups, VLAN tagging modes, NIC teaming, VMkernel services, and the commands to check ESXi networking."
tldr: "VMs connect to port groups on a virtual switch; the switch uses physical NICs (uplinks) to reach the network. Tag VLANs on the port group (VST), keep management, vMotion and storage on separate VMkernel adapters and VLANs, and give every switch at least two uplinks."
verified: 2026-12-21
sources:
  - {title: "Broadcom TechDocs · VMware vSphere", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere.html"}
  - {title: "Broadcom Developer · VMware PowerCLI", url: "https://developer.broadcom.com/powercli"}
---

## Building blocks

| Item | Role |
|---|---|
| Standard switch (vSS) | Configured per host |
| Distributed switch (vDS) | Configured once in vCenter, same on all hosts |
| Port group | Settings for connected VMs: VLAN, security, teaming |
| Uplink | Physical NIC (vmnic) used by the switch |
| VMkernel adapter (vmk) | The host's own IP interfaces: management, vMotion, storage, vSAN, FT |

## VLAN tagging modes

| Mode | Port group VLAN | Who tags | Use |
|---|---|---|---|
| EST (external switch tagging) | 0 / none | Physical switch (access port) | Rare |
| VST (virtual switch tagging) | 1-4094 | The virtual switch | **Standard practice**: physical port is a trunk |
| VGT (virtual guest tagging) | 4095 (vSS) / trunk range (vDS) | The VM itself | Firewalls, routers in VMs |

## Recommended layout

| Traffic | VMkernel | VLAN |
|---|---|---|
| Management | vmk0 | Management VLAN, not reachable from users |
| vMotion | vmk1 | Dedicated, non-routed |
| Storage (iSCSI / NFS) | vmk2 | Dedicated, non-routed, jumbo frames if end-to-end |
| VM networks | — | One port group per VLAN |

## Security policy (per port group)

| Setting | Recommended |
|---|---|
| Promiscuous mode | Reject (accept only for IDS / capture VMs) |
| MAC address changes | Reject |
| Forged transmits | Reject |

## Commands

:::cards
## ESXi shell
esxcli network nic list — physical NICs, link, speed
esxcli network vswitch standard list — standard switches and uplinks
esxcli network vswitch standard portgroup list — port groups and VLANs
esxcli network ip interface list — VMkernel adapters
vmkping -I vmk1 10.10.50.12 — test vMotion network from vmk1
## PowerCLI
Get-VirtualSwitch -VMHost CLX-ESX01.cyberlabx.lab — switches of a host
Get-VirtualPortGroup | Select-Object Name, VLanId, VirtualSwitchName — port groups
Get-VMHostNetworkAdapter -VMKernel | Select-Object VMHost, Name, IP, PortGroupName — VMkernel adapters
:::

## Pitfalls

- Physical switch port must be a **trunk** carrying all VLANs used by the port groups.
- MTU must match **end-to-end** (vmk, vSwitch, physical switch, storage) or jumbo frames break silently. Test with `vmkping -d -s 8972`.
- Management on the same VLAN as users exposes ESXi to every infected PC.
