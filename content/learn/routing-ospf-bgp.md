---
title: "OSPF and BGP in a nutshell"
summary: "Dynamic routing for sysadmins: what OSPF and BGP do, areas, neighbours and LSAs, eBGP vs iBGP, path selection, and the show commands to read a routing table on Cisco, FortiGate and Linux."
tldr: "OSPF is the routing protocol inside one organisation: routers share their links and each computes the shortest path. BGP connects organisations (and big internal networks): it exchanges reachability with policies, not shortest paths. Inside: OSPF. Towards providers or between sites over a provider: BGP."
verified: 2026-12-22
sources:
  - {title: "RFC 2328 · OSPF Version 2", url: "https://www.rfc-editor.org/rfc/rfc2328"}
  - {title: "RFC 5340 · OSPF for IPv6", url: "https://www.rfc-editor.org/rfc/rfc5340"}
  - {title: "RFC 4271 · A Border Gateway Protocol 4 (BGP-4)", url: "https://www.rfc-editor.org/rfc/rfc4271"}
  - {title: "Cisco · BGP best path selection algorithm", url: "https://www.cisco.com/c/en/us/support/docs/ip/border-gateway-protocol-bgp/13753-25.html"}
  - {title: "FRRouting documentation", url: "https://docs.frrouting.org/"}
---

![OSPF inside, BGP between organisations](../img/ospf-bgp.svg)

## OSPF vs BGP

| Item | OSPF | BGP |
|---|---|---|
| Type | Link state (interior gateway protocol) | Path vector (exterior gateway protocol) |
| Used | Inside one network (one autonomous system) | Between autonomous systems, and in large data centres |
| Transport | IP protocol 89 | TCP port 179 |
| Neighbours | Found automatically with hello packets (multicast 224.0.0.5) | Configured by hand, one by one |
| Path choice | Lowest total cost (based on interface bandwidth) | Policy: attributes like local preference, AS path length, MED |
| Convergence | Seconds | Slower by design; tuned with timers and BFD |
| Scale | Hundreds of routers with areas | The whole internet routing table |

## OSPF in short

- Every router floods **LSAs** (link state advertisements) describing its links. All routers in an area hold the same database and run the shortest path (Dijkstra) calculation.
- **Areas** limit flooding. Area 0 is the backbone; every other area connects to it through an area border router (ABR).
- On a shared segment (Ethernet with several routers) a **DR** and **BDR** are elected to reduce traffic.
- Neighbour states end at **Full** when databases are synchronised. A neighbour stuck in *ExStart* or *ExChange* often means an MTU mismatch.
- Hello and dead timers, area ID, subnet mask, authentication and MTU must match on both sides.

## BGP in short

- **eBGP** runs between different AS numbers (you and your provider). **iBGP** runs inside one AS.
- Routes received through iBGP are not passed to other iBGP peers: you need a full mesh or route reflectors.
- Best path is chosen in order. On Cisco the main steps are: highest weight (Cisco only), highest local preference, locally originated, shortest AS path, lowest origin, lowest MED, eBGP over iBGP, lowest IGP metric to the next hop.
- Use **prefix lists** in and out on every eBGP session. Never accept or advertise "everything".
- Private AS numbers: 64512 to 65534 (16-bit) for your own sites.

## Show commands

:::cards
## Cisco IOS
show ip route — routing table with the source of each route (O = OSPF, B = BGP)
show ip ospf neighbor — OSPF neighbours and their state
show ip ospf interface brief — OSPF interfaces, area, cost
show ip bgp summary — BGP peers, state, prefixes received
show ip bgp 198.51.100.0 — all paths for a prefix and the best one
## FortiGate
get router info routing-table all — routing table
get router info ospf neighbor — OSPF neighbours
get router info bgp summary — BGP peers
get router info bgp network — BGP table
## Linux (FRRouting)
vtysh -c "show ip route" — routing table from FRR
vtysh -c "show ip ospf neighbor" — OSPF neighbours
vtysh -c "show bgp summary" — BGP peers
ip route show — kernel routing table
:::

## Pitfalls

- Redistributing between OSPF and BGP in both directions without filters creates loops. Filter with route maps and tags.
- A BGP session that sits in *Active* is trying to connect and failing: check TCP 179, the peer IP and the AS number.
- OSPF cost is based on a reference bandwidth (100 Mbit/s by default on Cisco): 1G and 10G links get the same cost unless you raise it everywhere.

## Related scripts and tools

- Script [Invoke-ClxSshCommands](../scripts/invoke-clxsshcommands.html): run read-only show commands on many routers over SSH.
- [Routing basics](routing-basics.html) and the [Cisco IOS](../commands/cisco-ios.html) and [FortiGate](../commands/fortinet-cli.html) cheat sheets.
