---
title: "IPv6 basics: addresses, SLAAC, DHCPv6"
summary: "How IPv6 addresses are written, the address types, how hosts get an address with SLAAC or DHCPv6, and the commands to check it."
tldr: "IPv6 addresses are 128 bits. Every interface has a link-local address (fe80::/10). Hosts learn the default gateway from Router Advertisements, then build an address themselves (SLAAC) or get one from DHCPv6."
verified: 2026-12-22
sources:
  - {title: "RFC 4291 · IP Version 6 Addressing Architecture", url: "https://www.rfc-editor.org/rfc/rfc4291"}
  - {title: "RFC 5952 · Text representation of IPv6 addresses", url: "https://www.rfc-editor.org/rfc/rfc5952"}
  - {title: "RFC 4193 · Unique Local IPv6 Unicast Addresses", url: "https://www.rfc-editor.org/rfc/rfc4193"}
  - {title: "RFC 3849 · IPv6 documentation prefix", url: "https://www.rfc-editor.org/rfc/rfc3849"}
  - {title: "RFC 4861 · Neighbor Discovery for IPv6", url: "https://www.rfc-editor.org/rfc/rfc4861"}
  - {title: "RFC 4862 · IPv6 Stateless Address Autoconfiguration", url: "https://www.rfc-editor.org/rfc/rfc4862"}
  - {title: "RFC 8981 · Temporary address extensions for SLAAC", url: "https://www.rfc-editor.org/rfc/rfc8981"}
  - {title: "RFC 9915 · DHCPv6 (January 2026, replaces RFC 8415)", url: "https://www.rfc-editor.org/rfc/rfc9915"}
---

## Writing an address

An IPv6 address is 128 bits, written as 8 groups of 4 hexadecimal digits. To shorten it: drop leading zeros in each group, and replace one run of all-zero groups with `::` (only once in an address).

| Full form | Short form |
|---|---|
| `2001:0db8:0000:0000:0000:ff00:0042:8329` | `2001:db8::ff00:42:8329` |
| `0000:0000:0000:0000:0000:0000:0000:0001` | `::1` |

## Address types

| Prefix | Type | Use |
|---|---|---|
| `2000::/3` | Global unicast | Routed on the Internet |
| `fc00::/7` | Unique local (in practice `fd00::/8`) | Private networks, not routed on the Internet |
| `fe80::/10` | Link-local | Same link only, present on every IPv6 interface |
| `ff00::/8` | Multicast | One to many; `ff02::1` all nodes, `ff02::2` all routers |
| `::1/128` | Loopback | The host itself |
| `2001:db8::/32` | Documentation | Examples only |

There is no broadcast in IPv6: multicast replaces it.

## Neighbor Discovery replaces ARP

Neighbor Discovery uses ICMPv6 messages. Blocking all ICMPv6 on a firewall breaks IPv6.

| ICMPv6 type | Message | Purpose |
|---|---|---|
| 133 | Router Solicitation | Host asks for routers |
| 134 | Router Advertisement | Router announces prefix, default gateway and flags |
| 135 | Neighbor Solicitation | Find the link-layer address of a neighbour |
| 136 | Neighbor Advertisement | Answer to 135 |

## SLAAC and DHCPv6

The Router Advertisement (RA) tells the host what to do:

| RA setting | Result |
|---|---|
| Prefix with the A flag | SLAAC: the host builds its own address in that /64 |
| O flag ("other configuration") | Get extra settings (such as DNS servers) from DHCPv6 |
| M flag ("managed") | Get an address from DHCPv6 |

- The default gateway comes from the RA, not from DHCPv6.
- Before using an address, the host runs Duplicate Address Detection.
- Many systems also create temporary addresses that change over time, for privacy.
- DHCPv6 uses UDP port 546 on the client and 547 on the server or relay. The exchange is Solicit, Advertise, Request, Reply.

## Check it

```powershell run
Get-NetIPAddress -AddressFamily IPv6 | Sort-Object InterfaceAlias | Format-Table InterfaceAlias, IPAddress, PrefixLength, PrefixOrigin
Get-NetNeighbor -AddressFamily IPv6 | Where-Object State -ne 'Unreachable'
Get-NetRoute -AddressFamily IPv6 -DestinationPrefix '::/0'
```

```bash run
ip -6 addr show
ip -6 route show
ip -6 neigh show
```

```text run
show ipv6 interface brief
show ipv6 neighbors
show ipv6 route
```

## Pitfalls

- A link-local address needs the interface when you use it: `fe80::1%12` on Windows, `fe80::1%eth0` on Linux.
- IPv6 is often enabled even if nobody planned it. Monitor and filter it like IPv4; rogue Router Advertisements are a real risk (use RA Guard on switches).
- In a URL, put the address in brackets: `https://[2001:db8::10]/`.

See also [IPv4 subnetting](ipv4-subnetting.html), [DHCP](dhcp.html) and [DNS](dns.html).
