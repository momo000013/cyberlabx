---
title: "Switch vs router vs firewall"
summary: "What each device does, which layer it works on, and how they fit together in a network."
tldr: "A switch connects devices inside one network using MAC addresses (layer 2). A router connects networks using IP addresses (layer 3). A firewall decides which traffic may pass between them. An L3 switch routes between VLANs at wire speed but filters little."
verified: 2026-12-21
sources:
  - {title: "RFC 1812 · Requirements for IP Version 4 Routers", url: "https://www.rfc-editor.org/rfc/rfc1812"}
  - {title: "NIST SP 800-41 Rev. 1 · Guidelines on Firewalls and Firewall Policy", url: "https://csrc.nist.gov/pubs/sp/800/41/r1/final"}
---

## Side by side

| | Switch | Router | Firewall |
|---|---|---|---|
| Layer | 2 (data link) | 3 (network) | 3 to 7 |
| Decides by | Destination MAC | Destination IP and routing table | Rules: source, destination, port, user, application |
| Table | MAC address table (CAM) | Routing table | Rule base + connection state table |
| Connects | Devices of one network / VLAN | Different networks | Zones of different trust |
| Broadcasts | Forwards them in the VLAN | Stops them | Stops them |
| Typical place | Access and distribution | WAN, internet edge, between sites | Internet edge, between internal zones |

## How a switch learns

1. A frame arrives on port 3 from MAC `AA`: the switch notes "AA is on port 3".
2. The destination MAC `BB` is unknown: the switch **floods** the frame to all ports of the VLAN.
3. `BB` answers from port 7: the switch learns "BB is on port 7".
4. From now on, frames for `BB` go only to port 7.

## How they work together

```text
PC ── access switch ── core L3 switch ── firewall ── router/ISP ── internet
         (VLAN 20)      (routes VLANs)    (rules)      (NAT)
```

On small sites one appliance (for example a Sophos or FortiGate) is router, firewall and VPN at once.

## Commands

:::cards
## Switch (Cisco IOS)
show mac address-table — MAC to port
show spanning-tree — loop protection state
## Router
show ip route — routing table
show arp — IP to MAC of neighbours
## Host
arp -a — Windows/Linux ARP cache
tracert 10.20.1.10 — routers crossed (Windows)
:::

## Pitfalls

- Routing between VLANs on the core switch is fast but usually **unfiltered**: users can reach servers on any port. Put sensitive VLANs behind the firewall.
- A **switching loop** without spanning tree takes down the whole VLAN in seconds (broadcast storm). Never disable STP.
- A **hub** (layer 1) repeats everything to every port. If you still find one, replace it.
