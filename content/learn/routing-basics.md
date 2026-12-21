---
title: "Routing basics"
summary: "How a router chooses a path - longest prefix match, administrative distance, static routes, default route - and how to read a routing table."
tldr: "A router sends each packet to the most specific matching route (longest prefix). If two sources know the same prefix, the lowest administrative distance wins. No match and no default route = packet dropped."
verified: 2026-12-21
sources:
  - {title: "RFC 1812 · Requirements for IP Version 4 Routers", url: "https://www.rfc-editor.org/rfc/rfc1812"}
  - {title: "RFC 4632 · CIDR (longest-match routing)", url: "https://www.rfc-editor.org/rfc/rfc4632"}
  - {title: "Cisco · What is administrative distance?", url: "https://www.cisco.com/c/en/us/support/docs/ip/border-gateway-protocol-bgp/15986-admin-distance.html"}
  - {title: "Microsoft Learn · route command", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/route_ws2008"}
  - {title: "Microsoft Learn · Get-NetRoute", url: "https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-netroute"}
---

## How a router decides

For each packet, the router looks at the **destination IP** and its routing table:

1. **Longest prefix match.** Among all routes that contain the destination, the most specific wins. For `10.10.20.5`, a route to `10.10.20.0/24` beats `10.10.0.0/16`, which beats `0.0.0.0/0`.
2. **Administrative distance** (Cisco term) decides between sources that know the *same* prefix: a static route beats OSPF, which beats RIP.
3. **Metric** decides between routes of the same protocol.
4. No match and no default route → the packet is dropped and an ICMP "destination unreachable" may be sent back.

## Administrative distance (Cisco defaults)

| Source | Distance |
|---|---|
| Connected interface | 0 |
| Static route | 1 |
| eBGP | 20 |
| EIGRP (internal) | 90 |
| OSPF | 110 |
| IS-IS | 115 |
| RIP | 120 |
| iBGP | 200 |

## Static and default routes

```cisco extract
! Default route: everything unknown goes to the firewall
ip route 0.0.0.0 0.0.0.0 10.10.0.1
! A specific network behind another router
ip route 10.20.0.0 255.255.0.0 10.10.0.254
! Floating static route: only used if the main path disappears (distance 200)
ip route 0.0.0.0 0.0.0.0 192.0.2.1 200
```

## Read the routing table

:::cards
## Cisco IOS
show ip route — full table, code letter = source (C, S, O, B…)
show ip route 10.10.20.5 — which route a given address uses
show ip interface brief — interfaces, IPs and state
## Windows
route print -4 — IPv4 routing table
Get-NetRoute -AddressFamily IPv4 — PowerShell version
Find-NetRoute -RemoteIPAddress 10.10.20.5 — route and source IP used for one destination
## Linux
ip route — routing table
ip route get 10.10.20.5 — route used for one destination
:::

```powershell run
route /p add 10.20.0.0 mask 255.255.0.0 10.10.0.254
```

`/p` makes the route persistent across reboots. Without it, the route is lost at restart.

## Pitfalls

- **Asymmetric routing**: the reply comes back by another path and a stateful firewall drops it. Check routes in both directions.
- A host with **two default gateways** (two NICs) picks one by metric, often not the one you expect.
- Forgetting the **return route**: the remote network can reach you only if its router knows how to send traffic back.
