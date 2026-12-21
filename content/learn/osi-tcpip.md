---
title: "OSI and TCP/IP models"
summary: "The 7 OSI layers and the 4 TCP/IP layers, what lives on each one, and how to troubleshoot layer by layer."
tldr: "The OSI model splits networking into 7 layers, TCP/IP into 4. Real networks run TCP/IP; OSI is the shared vocabulary (\"it's a layer 2 problem\"). Troubleshoot bottom-up - cable, link, IP, port, application."
verified: 2026-12-21
sources:
  - {title: "ISO/IEC 7498-1 · OSI Basic Reference Model", url: "https://www.iso.org/standard/20269.html"}
  - {title: "RFC 1122 · Requirements for Internet Hosts, Communication Layers", url: "https://www.rfc-editor.org/rfc/rfc1122"}
  - {title: "RFC 791 · Internet Protocol (IPv4)", url: "https://www.rfc-editor.org/rfc/rfc791"}
---

## The layers side by side

![osi encapsulation diagram](../img/osi-encapsulation.svg)


| # | OSI layer | TCP/IP layer | Unit | Examples | Devices |
|---|---|---|---|---|---|
| 7 | Application | Application | Data | HTTP, DNS, SMTP, SSH, RDP, LDAP | Proxy, WAF |
| 6 | Presentation | Application | Data | TLS, character encoding, compression | |
| 5 | Session | Application | Data | RPC, SMB sessions, NetBIOS | |
| 4 | Transport | Transport | Segment / datagram | TCP, UDP | Firewall (stateful) |
| 3 | Network | Internet | Packet | IPv4, IPv6, ICMP, IPsec | Router, L3 switch |
| 2 | Data link | Link | Frame | Ethernet, 802.1Q VLAN, Wi-Fi, ARP | Switch, access point |
| 1 | Physical | Link | Bits | Copper, fibre, radio | Cable, hub, transceiver |

A common memory aid, top to bottom: **All People Seem To Need Data Processing**.

## How it works: encapsulation

Each layer wraps the data of the layer above with its own header:

1. The application produces data (for example an HTTP request).
2. TCP adds a header with source and destination **ports** → segment.
3. IP adds a header with source and destination **IP addresses** → packet.
4. Ethernet adds a header with source and destination **MAC addresses** and a trailer (FCS) → frame.
5. The network card sends the frame as bits.

The receiver does the reverse. A router only looks up to layer 3 (IP); a switch only up to layer 2 (MAC).

## Troubleshoot layer by layer

:::cards
## Layer 1-2: link
Get-NetAdapter — Windows, link status and speed
ip link show — Linux, interface state
show interfaces status — Cisco IOS, port up/down, VLAN, speed
## Layer 2: neighbours
arp -a — Windows, IP to MAC table
ip neigh — Linux, IP to MAC table
show mac address-table — Cisco IOS, MAC to port
## Layer 3: IP
ping 10.10.1.1 — reachability (ICMP)
tracert 8.8.8.8 — Windows, path hop by hop
traceroute 8.8.8.8 — Linux, path hop by hop
## Layer 4: port
Test-NetConnection CLX-SRV01 -Port 443 — Windows, TCP port test
nc -zv CLX-SRV01 443 — Linux, TCP port test
## Layer 7: application
Resolve-DnsName www.example.com — DNS answer
curl -I https://www.example.com — HTTP headers
:::

## Pitfalls

- A failed ping does not prove the host is down: many firewalls block ICMP. Test the real port (layer 4) too.
- "The network is slow" is usually not layer 1. Check DNS and the application before blaming cables.
- TLS sits between layers 4 and 7 in practice. Do not waste time arguing about which layer something "really" belongs to: what matters is the order you test in.
