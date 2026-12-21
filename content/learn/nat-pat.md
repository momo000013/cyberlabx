---
title: "NAT and PAT"
summary: "How network address translation works, static NAT vs dynamic NAT vs PAT (overload), port forwarding, and the Cisco commands."
tldr: "NAT rewrites addresses at the network edge so private hosts (RFC 1918) can reach the internet. PAT (\"overload\") lets many hosts share one public IP by tracking source ports. Port forwarding (static NAT with ports) publishes an inside server."
verified: 2026-12-21
sources:
  - {title: "RFC 3022 · Traditional IP Network Address Translator", url: "https://www.rfc-editor.org/rfc/rfc3022"}
  - {title: "RFC 1918 · Address Allocation for Private Internets", url: "https://www.rfc-editor.org/rfc/rfc1918"}
  - {title: "Cisco · Configure Network Address Translation (sample configurations)", url: "https://www.cisco.com/c/en/us/support/docs/ip/network-address-translation-nat/13772-12.html"}
  - {title: "Cisco · NAT FAQ", url: "https://www.cisco.com/c/en/us/support/docs/ip/network-address-translation-nat/26704-nat-faq-00.html"}
---

## How it works, step by step

![nat pat diagram](../img/nat-pat.svg)


1. PC `10.10.20.15` sends a packet to `203.0.113.80:443` from source port `51000`.
2. The router replaces the source with its public address `198.51.100.10` and, with PAT, a free port such as `62001`.
3. It writes the mapping in its **translation table**: `10.10.20.15:51000 ↔ 198.51.100.10:62001`.
4. The reply arrives at `198.51.100.10:62001`. The router finds the entry and sends it back to `10.10.20.15:51000`.
5. The entry expires after a timeout when the connection is idle.

## Types of NAT

| Type | Mapping | Use |
|---|---|---|
| Static NAT | 1 inside IP ↔ 1 public IP, permanent | Publish a server with its own public IP |
| Static PAT (port forwarding) | Public IP:port → inside IP:port | Publish one service (e.g. 443) of an inside server |
| Dynamic NAT | Inside IPs ↔ pool of public IPs | Rare today |
| PAT / overload | Many inside IPs ↔ 1 public IP, by port | Internet access for a whole site |

Cisco vocabulary: **inside local** = the private address, **inside global** = the public address it is translated to.

## Configure (Cisco IOS)

```cisco extract
interface GigabitEthernet0/1
 description LAN
 ip address 10.10.20.1 255.255.255.0
 ip nat inside
!
interface GigabitEthernet0/0
 description Internet
 ip address 198.51.100.10 255.255.255.248
 ip nat outside
!
! Which inside addresses may be translated
ip access-list standard NAT-INSIDE
 permit 10.10.0.0 0.0.255.255
!
! PAT: everyone shares the outside interface address
ip nat inside source list NAT-INSIDE interface GigabitEthernet0/0 overload
!
! Port forwarding: HTTPS to an inside web server
ip nat inside source static tcp 10.10.30.20 443 198.51.100.10 443 extendable
```

## Check

:::cards
## Translations
show ip nat translations — active mappings
show ip nat statistics — hits, misses, inside/outside interfaces
clear ip nat translation * — flush dynamic entries (drops active sessions)
:::

## Pitfalls

- NAT is **not a firewall**. It hides addresses, it does not filter. Keep real access rules.
- Protocols that carry IP addresses inside the payload (SIP, FTP active, some VPNs) need helpers (ALG) or NAT traversal.
- Do not use `permit any` in the access list that selects addresses for NAT: Cisco documents that NAT does not support it and it can translate router traffic too.
- Logs on the inside server show the real client IP only for port forwarding. Behind PAT, the internet only ever sees the one public IP: keep NAT logs if you must trace who did what.
