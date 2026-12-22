---
title: "Cisco IOS cheat sheet"
summary: "Modes, show commands, interface and VLAN configuration, routing, saving, and the basic hardening every Cisco switch and router needs."
tldr: "User EXEC (>), privileged EXEC (#), global config ((config)#). Check with show, change in configure terminal, save with copy running-config startup-config. Harden every device: SSH v2 only, no Telnet, local or AAA logins, password encryption, banner, NTP and syslog."
verified: 2026-12-21
sources:
  - {title: "Cisco · Guide to harden Cisco IOS devices", url: "https://www.cisco.com/c/en/us/support/docs/ip/access-lists/13608-21.html"}
  - {title: "Cisco · Configure 802.1Q trunking between Catalyst switches", url: "https://www.cisco.com/c/en/us/support/docs/switches/catalyst-6000-series-switches/10599-88.html"}
---

## Before you start

- You need: Console or SSH access; privileged EXEC (`enable`) for most commands.
- Good to know: `show` commands only read; anything typed in configuration mode changes the device at once. Syntax varies between IOS versions and models.

## Modes

| Prompt | Mode | Get there |
|---|---|---|
| `Switch>` | User EXEC | Login |
| `Switch#` | Privileged EXEC | `enable` |
| `Switch(config)#` | Global configuration | `configure terminal` |
| `Switch(config-if)#` | Interface configuration | `interface Gi1/0/1` |

`exit` goes back one level, `end` (or Ctrl+Z) back to privileged EXEC. `do show …` runs a show command from config mode.

:::cards
## Look
show running-config — active configuration
show running-config interface Gi1/0/1 — one interface only
show version — model, IOS version, uptime, last reload reason
show ip interface brief — interfaces, IP, up/down
show interfaces status — switch ports, VLAN, speed, duplex
show interfaces Gi1/0/1 — counters, errors, CRC
## Layer 2
show vlan brief — VLANs and their ports
show interfaces trunk — trunks and allowed VLANs
show mac address-table address aaaa.bbbb.cccc — where is this MAC
show spanning-tree vlan 20 — STP state
show cdp neighbors detail — what is connected (Cisco devices)
show lldp neighbors — neighbours (multi-vendor, if LLDP enabled)
## Layer 3
show ip route — routing table
show ip arp — ARP table
ping 10.10.1.1 source Vlan20 — ping from a given interface
traceroute 8.8.8.8 — path
## Logs and save
show logging — local log buffer
copy running-config startup-config — save (or "write memory")
show archive — configuration archive, if enabled
:::

## Configure an access port

```cisco extract
interface GigabitEthernet1/0/10
 description CLX-WS01
 switchport mode access
 switchport access vlan 20
 spanning-tree portfast
 spanning-tree bpduguard enable
 no shutdown
```

## Baseline hardening

```cisco extract
hostname CLX-SW01
ip domain-name cyberlabx.lab
service password-encryption
enable secret <strong-secret>
username clx.admin privilege 15 algorithm-type scrypt secret <strong-secret>
!
crypto key generate rsa modulus 2048
ip ssh version 2
!
line vty 0 15
 transport input ssh
 login local
 exec-timeout 10 0
 access-class MGMT-ONLY in
!
ip access-list standard MGMT-ONLY
 permit 10.10.99.0 0.0.0.255
!
no ip http server
no ip http secure-server
banner login ^Authorised access only.^
ntp server 10.10.1.10
logging host 10.10.1.50
```

Use `enable secret`, never `enable password` (weak, reversible). `algorithm-type scrypt` for local users needs a recent IOS release; on old releases plain `secret` is the fallback.

## Pitfalls

- Changes are live immediately but **lost at reboot** until you save.
- `reload in 10` before a risky remote change: if you lock yourself out, the device reboots to the saved config in 10 minutes. Cancel with `reload cancel`.
- Unused ports: `shutdown` and put them in an unused VLAN.
