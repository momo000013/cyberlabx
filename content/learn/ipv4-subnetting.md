---
title: "IPv4 and subnetting"
summary: "IPv4 addresses, masks, CIDR, private ranges and how to subnet quickly by hand."
tldr: "An IPv4 address is 32 bits. The mask (or /prefix) says how many bits are the network. Hosts per subnet = 2^(32 - prefix) - 2. Private ranges are 10/8, 172.16/12 and 192.168/16."
verified: 2026-12-21
sources:
  - {title: "RFC 791 · Internet Protocol", url: "https://www.rfc-editor.org/rfc/rfc791"}
  - {title: "RFC 4632 · Classless Inter-domain Routing (CIDR)", url: "https://www.rfc-editor.org/rfc/rfc4632"}
  - {title: "RFC 1918 · Address Allocation for Private Internets", url: "https://www.rfc-editor.org/rfc/rfc1918"}
  - {title: "RFC 6890 · Special-Purpose IP Address Registries", url: "https://www.rfc-editor.org/rfc/rfc6890"}
  - {title: "RFC 5737 · IPv4 Address Blocks Reserved for Documentation", url: "https://www.rfc-editor.org/rfc/rfc5737"}
  - {title: "RFC 3021 · Using 31-Bit Prefixes on IPv4 Point-to-Point Links", url: "https://www.rfc-editor.org/rfc/rfc3021"}
---

## How it works

An address like `10.10.1.25/24` has two parts:

- **Network part**: the first 24 bits → `10.10.1.0`
- **Host part**: the last 8 bits → host `.25`

Two addresses in each subnet are reserved: the **network address** (all host bits 0) and the **broadcast address** (all host bits 1). Exception: a /31 on a point-to-point link uses both addresses (RFC 3021), and a /32 is a single host.

## Cheat table

| Prefix | Mask | Addresses | Usable hosts | Block size (last octet) |
|---|---|---|---|---|
| /24 | 255.255.255.0 | 256 | 254 | 256 |
| /25 | 255.255.255.128 | 128 | 126 | 128 |
| /26 | 255.255.255.192 | 64 | 62 | 64 |
| /27 | 255.255.255.224 | 32 | 30 | 32 |
| /28 | 255.255.255.240 | 16 | 14 | 16 |
| /29 | 255.255.255.248 | 8 | 6 | 8 |
| /30 | 255.255.255.252 | 4 | 2 | 4 |
| /31 | 255.255.255.254 | 2 | 2 (point-to-point) | 2 |
| /32 | 255.255.255.255 | 1 | 1 (host route) | 1 |
| /23 | 255.255.254.0 | 512 | 510 | 2 in 3rd octet |
| /22 | 255.255.252.0 | 1024 | 1022 | 4 in 3rd octet |
| /16 | 255.255.0.0 | 65,536 | 65,534 | 1 in 2nd octet |

## Subnet by hand in 4 steps

Example: which subnet is `10.10.1.77/27` in?

1. Block size for /27 = 256 - 224 = **32**.
2. Multiples of 32: 0, 32, **64**, 96… 77 falls between 64 and 96.
3. Network = `10.10.1.64`, broadcast = `10.10.1.95` (next block minus 1).
4. Usable hosts = `10.10.1.65` to `10.10.1.94`.

## Ranges to know

| Range | Use |
|---|---|
| 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16 | Private (RFC 1918), not routed on the internet |
| 127.0.0.0/8 | Loopback |
| 169.254.0.0/16 | Link-local (APIPA): the host got no DHCP answer |
| 100.64.0.0/10 | Carrier-grade NAT (shared address space) |
| 192.0.2.0/24, 198.51.100.0/24, 203.0.113.0/24 | Documentation only, safe for examples |
| 224.0.0.0/4 | Multicast |

## Commands

```powershell run
Get-NetIPAddress -AddressFamily IPv4 | Select-Object InterfaceAlias, IPAddress, PrefixLength
```

```bash run
ip -4 addr show
```

## Pitfalls

- An address in `169.254.x.x` means DHCP failed, not that the network is fine.
- Two hosts with different masks on the same segment will disagree on who is "local": one replies via the gateway, the other directly. Symptoms look random.
- Overlapping private ranges break VPNs between sites (both sides use 192.168.1.0/24). Plan unique ranges early.
