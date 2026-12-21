---
title: "How DHCP works"
summary: "The DORA exchange, leases, options, relays, and how to configure and debug DHCP on Windows and Cisco."
tldr: "A client broadcasts Discover, the server Offers an address, the client Requests it and the server Acknowledges (DORA). Across VLANs you need a relay (ip helper-address). No answer = 169.254.x.x."
verified: 2026-12-21
sources:
  - {title: "RFC 2131 · Dynamic Host Configuration Protocol", url: "https://www.rfc-editor.org/rfc/rfc2131"}
  - {title: "RFC 2132 · DHCP Options and BOOTP Vendor Extensions", url: "https://www.rfc-editor.org/rfc/rfc2132"}
  - {title: "Microsoft Learn · ipconfig", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig"}
  - {title: "Microsoft Learn · DhcpServer PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/dhcpserver/"}
---

## DORA: the four messages

![dhcp dora diagram](../img/dhcp-dora.svg)


| Step | Message | From → To | Ports |
|---|---|---|---|
| 1 | **D**iscover | Client → broadcast | UDP 68 → 67 |
| 2 | **O**ffer | Server → client | UDP 67 → 68 |
| 3 | **R**equest | Client → broadcast ("I take this one") | UDP 68 → 67 |
| 4 | **A**ck | Server → client | UDP 67 → 68 |

The client then holds a **lease**. At 50% of the lease time (T1) it tries to renew with the same server; at 87.5% (T2) it asks any server.

## Common options

| Option | Content |
|---|---|
| 3 | Default gateway (router) |
| 6 | DNS servers |
| 15 | DNS domain name |
| 42 | NTP servers |
| 51 | Lease time |
| 66 / 67 | Boot server and boot file (PXE) |

## Relay across VLANs

DHCP Discover is a broadcast: it does not cross a router. On the router or L3 switch interface of each client VLAN, a **relay** forwards it to the server as unicast.

```cisco extract
interface Vlan20
 ip address 10.10.20.1 255.255.255.0
 ip helper-address 10.10.1.10
```

## Cisco IOS as DHCP server

```cisco extract
ip dhcp excluded-address 10.10.20.1 10.10.20.10
ip dhcp pool VLAN20
 network 10.10.20.0 255.255.255.0
 default-router 10.10.20.1
 dns-server 10.10.1.10 10.10.1.11
 domain-name cyberlabx.lab
 lease 8
```

## Commands

:::cards
## Client (Windows)
ipconfig /all — lease, DHCP server, options received
ipconfig /release — give the address back
ipconfig /renew — ask for a new lease
## Windows DHCP server
Get-DhcpServerv4Scope — list scopes
Get-DhcpServerv4Lease -ScopeId 10.10.20.0 — active leases
Get-DhcpServerv4ScopeStatistics — free and used addresses
## Cisco IOS
show ip dhcp binding — leases given
show ip dhcp pool — pool usage
show ip dhcp conflict — address conflicts detected
:::

## Pitfalls

- **169.254.x.x** on a client = no DHCP answer. Check the relay (`ip helper-address`) and the VLAN before the server.
- A **rogue DHCP server** (home router plugged in) hands out wrong gateways. Enable **DHCP snooping** on switches.
- A full scope fails silently: clients just get nothing. Watch scope usage.
- Two Windows DHCP servers without failover on the same scope = duplicate addresses. Use DHCP failover, not two independent scopes.
