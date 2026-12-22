---
title: "Sophos Firewall console"
summary: "How to reach the Sophos Firewall (XG / XGS) console over SSH, the difference between Device Console and Advanced Shell, and the commands used for troubleshooting."
tldr: "SSH as admin opens a menu. 4 = Device Console (Sophos CLI: ping, dnslookup, tcpdump, drop-packet-capture, system diagnostics). 5 > 3 = Advanced Shell (Linux-like: logs in /log, service -S, conntrack, drppkt). Prefer the Device Console; use the Advanced Shell read-only unless Sophos support asks otherwise."
verified: 2026-12-21
sources:
  - {title: "Sophos · Firewall Command Line Console guide", url: "https://docs.sophos.com/nsg/sophos-firewall/19.0/help/en-us/webhelp/onlinehelp/CommandLineHelp/"}
  - {title: "Sophos Community · CLI troubleshooting tools", url: "https://community.sophos.com/sophos-xg-firewall/f/recommended-reads/117389/sophos-xg-cli-troubleshooting-tools"}
  - {title: "Avanet (Sophos partner) · Sophos Firewall CLI troubleshooting commands", url: "https://www.avanet.com/en/kb/sophos-firewall-troubleshooting-basic-commands/"}
---

## Before you start

- You need: Console or SSH access with the `admin` account.
- Good to know: Captures and log reading observe; settings changed in the Device Console or Advanced Shell apply to the firewall. Menus vary between SFOS versions.

## Getting in

1. Allow SSH on the **LAN or management zone only**: Administration > Device access.
2. Connect: `ssh admin@10.10.99.1`.
3. The console menu appears:
   - **4. Device Console**: Sophos CLI, the safe choice for network and diagnostic commands.
   - **5. Device Management > 3. Advanced Shell**: Linux-like shell with logs and low-level tools.

The two environments use **different syntax**: a command from one often does not exist in the other.

:::cards
## Device Console: network
ping 10.10.1.10 count 4 — reachability
traceroute 8.8.8.8 — path
dnslookup host cyberlabx.lab — DNS resolution from the firewall
show interfaces — interface state
## Device Console: capture
tcpdump 'host 10.10.1.10 and port 443' — live packet capture
drop-packet-capture 'host 10.10.1.10' — packets dropped by the firewall
## Device Console: system
system diagnostics show version-info — firmware version
system diagnostics show cpu — CPU usage
system diagnostics show disk — disk usage
system diagnostics utilities connections — current connections
## Advanced Shell: logs and services
cd /log — log directory
tail -f ips.log — follow a log live
grep -i error ips.log — search a log
service -S — status of all services
## Advanced Shell: traffic
conntrack -L — active connections with the firewall rule ID
drppkt host 10.10.10.1 and port 21 — dropped packets with filter
bwmon -u bits -T avg -t 3000 — bandwidth per interface
:::

## Useful logs (Advanced Shell, /log)

| File | Content |
|---|---|
| `ips.log` | Intrusion prevention engine |
| `awarrenhttp.log` | Web proxy |
| `strongswan.log` | IPsec VPN |
| `charon.log` | IPsec daemon details |
| `csc.log` | Central service controller (configuration changes) |
| `sslvpn.log` | SSL VPN |

File names can change between firmware versions: list `/log` first.

## Pitfalls

- The Advanced Shell can break the appliance. Use it to **read**; change things only through the web admin or the Device Console, or with Sophos support.
- `tcpdump` captures can be large: always filter on a host or port.
- Changes in the Advanced Shell are often not persistent and are lost at the next reboot or firmware update.

Related: [Sophos Firewall hardening](../harden/sophos-xgs-hardening.html)
