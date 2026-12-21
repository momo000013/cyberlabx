---
title: "VLANs and trunking"
summary: "What a VLAN is, access vs trunk ports, 802.1Q tagging, the native VLAN and the Cisco commands to configure and check it."
tldr: "A VLAN splits one switch into separate layer 2 networks. Access ports carry one untagged VLAN; trunk ports carry many VLANs with 802.1Q tags. Traffic between VLANs needs a router or L3 switch - and a firewall if you want control."
verified: 2026-12-21
sources:
  - {title: "IEEE 802.1Q · Bridges and Bridged Networks", url: "https://standards.ieee.org/ieee/802.1Q/10323/"}
  - {title: "Cisco · Configure 802.1Q trunking between Catalyst switches", url: "https://www.cisco.com/c/en/us/support/docs/switches/catalyst-6000-series-switches/10599-88.html"}
  - {title: "Cisco · Catalyst 3560 configuration guide, Configuring VLANs", url: "https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst3560/software/release/12-2_25_sea/configuration/guide/3560scg/swvlan.html"}
---

## How it works

Without VLANs, every port of a switch is in the same broadcast domain. With VLANs, each port belongs to a VLAN number (1-4094) and only talks to ports of the same VLAN.

| Port type | Carries | Tagging | Typical device |
|---|---|---|---|
| Access | One VLAN | Untagged | PC, printer, server with one network |
| Trunk | Many VLANs | 802.1Q tag (4 bytes, holds the VLAN ID) | Uplink to another switch, hypervisor, firewall |

The **native VLAN** of a trunk is sent untagged. Both ends must agree on it, otherwise traffic leaks between VLANs.

Hosts in different VLANs cannot talk directly. Routing between VLANs is done by:

- a **router-on-a-stick**: one trunk to a router with one sub-interface per VLAN
- an **L3 switch**: one SVI (`interface Vlan20`) per VLAN
- a **firewall**: same idea, with rules between VLANs (best for security)

## Configure (Cisco IOS)

```cisco extract
vlan 20
 name USERS
vlan 30
 name SERVERS
!
interface GigabitEthernet1/0/5
 description PC
 switchport mode access
 switchport access vlan 20
 spanning-tree portfast
!
interface GigabitEthernet1/0/48
 description Uplink to core
 switchport trunk encapsulation dot1q
 switchport mode trunk
 switchport trunk allowed vlan 20,30
 switchport trunk native vlan 999
 switchport nonegotiate
```

`switchport trunk encapsulation dot1q` is only needed (and only accepted) on switches that also support ISL. On most current switches 802.1Q is the only option.

## Check

:::cards
## VLANs
show vlan brief — VLANs and their access ports
show interfaces status — port, VLAN, speed, state
## Trunks
show interfaces trunk — trunk ports, native VLAN, allowed VLANs
show interfaces Gi1/0/48 switchport — mode and encapsulation of one port
## Layer 2 table
show mac address-table vlan 20 — MAC addresses learned in VLAN 20
:::

## Pitfalls and security

- **Native VLAN mismatch** between two ends leaks traffic from one VLAN to another. Use an unused VLAN (for example 999) as native on all trunks.
- Leave **unused ports shut down** and in an unused VLAN, not in VLAN 1.
- Disable **DTP** (`switchport nonegotiate`, or `switchport mode access` on user ports): a device that negotiates a trunk can reach every VLAN (VLAN hopping).
- Limit each trunk to the VLANs it really needs (`allowed vlan`). "All VLANs" is the default.
