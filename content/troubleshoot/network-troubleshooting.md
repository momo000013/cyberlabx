---
title: "No network connectivity"
summary: "A step-by-step method to find why a host cannot reach something: link, IP, gateway, DNS, route, port, firewall, application."
tldr: "Go bottom-up and stop at the first failure: link up? valid IP (not 169.254)? gateway answers? name resolves? route exists? port open? Each step has one command. Most cases end at DHCP, DNS or a firewall rule."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Test-NetConnection", url: "https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection"}
  - {title: "Microsoft Learn · ipconfig", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig"}
  - {title: "Microsoft Learn · Resolve-DnsName", url: "https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname"}
  - {title: "Microsoft Learn · Packet Monitor (pktmon)", url: "https://learn.microsoft.com/en-us/windows-server/networking/technologies/pktmon/pktmon"}
  - {title: "Microsoft Learn · pktmon command syntax", url: "https://learn.microsoft.com/en-us/windows-server/networking/technologies/pktmon/pktmon-syntax"}
---

## Before you start

- You need: Access to the affected machine; administrator rights for captures.
- Good to know: Tests only read, except commands that release, renew or reset the network. Captures can contain sensitive data.

## The method

| # | Question | Windows | Linux | If it fails |
|---|---|---|---|---|
| 1 | Is the link up? | `Get-NetAdapter` | `ip link` | Cable, switch port shut, wrong VLAN, Wi-Fi |
| 2 | Do I have a valid IP? | `ipconfig /all` | `ip a` | 169.254.x.x = no DHCP: see [DHCP](../learn/dhcp.html) |
| 3 | Does the gateway answer? | `ping 10.10.20.1` | `ping -c 3 10.10.20.1` | Wrong VLAN, wrong mask, gateway down |
| 4 | Does the name resolve? | `Resolve-DnsName CLX-SRV01` | `dig CLX-SRV01.cyberlabx.lab` | DNS server, suffix, record: see [DNS](../learn/dns.html) |
| 5 | Is there a route? | `tracert -d 10.30.1.10` | `traceroute -n 10.30.1.10` | Where it stops = where to look |
| 6 | Is the port open? | `Test-NetConnection CLX-SRV01 -Port 443` | `nc -zv CLX-SRV01 443` | Firewall rule, service stopped |
| 7 | Does the service answer? | `curl.exe -I https://CLX-SRV01` | `curl -I https://CLX-SRV01` | Application, certificate, authentication |

## Read the symptoms

| Symptom | Likely cause |
|---|---|
| Ping by IP works, by name fails | DNS |
| Works for some sites only | DNS, proxy, MTU, or firewall filtering |
| Port test times out | Firewall drops the traffic, or no route back |
| Port test "connection refused" quickly | Host reachable, nothing listening on that port |
| Works from one VLAN, not another | Inter-VLAN firewall rule or ACL |
| Slow then times out on large transfers | MTU / fragmentation (VPN, tunnels) |
| Works by IP for HTTPS but certificate error | Using the IP instead of the name on the certificate |

## Go deeper

:::cards
## Capture on Windows (no install)
pktmon start -c -p 0 — start capture, full packets (admin)
pktmon stop — stop, writes PktMon.etl in the current folder
pktmon etl2txt PktMon.etl — readable text; the ETL can also be converted to pcapng for Wireshark
## Capture on Linux
tcpdump -ni eth0 host 10.30.1.10 and port 443 — live capture of one flow
tcpdump -ni eth0 -w /tmp/cap.pcap — write to a file for Wireshark
## MTU test
ping 10.30.1.10 -f -l 1472 — Windows, don't fragment, 1472 + 28 = 1500
ping -M do -s 1472 10.30.1.10 — Linux equivalent
:::

## Pitfalls

- A failed ping is not proof: many hosts and firewalls block ICMP. Always test the real port too.
- Check **both directions**: the return route or the reply rule is often the missing part.
- Change one thing at a time, and write down what you changed.
