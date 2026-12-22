---
title: "Nmap cheat sheet"
summary: "Nmap for admins and blue teams: host discovery, port scans, service and version detection, OS detection, NSE scripts, timing and output formats, with the scans to run on your own networks."
tldr: "Scan only networks you own or are allowed to test. Start with host discovery (-sn), then a port scan of the live hosts, then -sV for versions. -sS needs root or admin; without it Nmap does a TCP connect scan. Save results with -oA to compare over time."
verified: 2026-12-22
sources:
  - {title: "Nmap Reference Guide (man page)", url: "https://nmap.org/book/man.html"}
  - {title: "Nmap · Port scanning techniques", url: "https://nmap.org/book/man-port-scanning-techniques.html"}
  - {title: "Nmap · Host discovery", url: "https://nmap.org/book/man-host-discovery.html"}
  - {title: "Nmap Scripting Engine documentation", url: "https://nmap.org/nsedoc/"}
---

## Before you start

- You need: Nmap installed (Windows installer with Npcap, or the package of your Linux distribution), and written permission for any network that is not yours.
- Good to know: scans can trigger IDS alerts and, rarely, crash fragile devices (old printers, industrial systems). Tell the network and security teams before scanning.

## Commands

:::cards
## Discover hosts
nmap -sn 10.10.1.0/24 — which hosts are up (no port scan)
nmap -sn -PS22,443,3389 10.10.1.0/24 — discovery with TCP SYN probes on chosen ports
nmap -Pn 10.10.1.20 — skip discovery, scan even if the host does not answer ping
nmap -sL 10.10.1.0/28 — list targets and reverse DNS only, sends nothing to the hosts
## Scan ports
nmap 10.10.1.20 — the 1000 most common TCP ports
nmap -p 22,80,443,3389 10.10.1.20 — chosen ports
nmap -p- 10.10.1.20 — all 65535 TCP ports
nmap --top-ports 100 10.10.1.0/24 — the 100 most common ports on a subnet
nmap -sS 10.10.1.20 — SYN scan (root or admin, the default when privileged)
nmap -sT 10.10.1.20 — full TCP connect scan (no privileges needed)
nmap -sU --top-ports 50 10.10.1.20 — the 50 most common UDP ports (slow)
## Services and OS
nmap -sV 10.10.1.20 — service and version detection
nmap -O 10.10.1.20 — OS detection (root or admin)
nmap -A 10.10.1.20 — OS, versions, default scripts and traceroute
## NSE scripts
nmap --script ssl-enum-ciphers -p 443 web01.cyberlabx.lab — TLS versions and ciphers offered
nmap --script smb-protocols -p 445 10.10.1.30 — SMB versions (SMBv1 still on?)
nmap --script ssh2-enum-algos -p 22 10.10.1.20 — SSH algorithms offered
nmap --script dns-recursion -sU -p 53 10.10.1.10 — open recursive resolver?
nmap --script-help smb-protocols — what a script does
## Speed and output
nmap -T4 10.10.1.0/24 — faster timing (T3 is the default)
nmap --max-rate 100 10.10.1.0/24 — at most 100 packets per second
nmap -oA scan-2026-12-22 10.10.1.0/24 — normal, XML and grepable output files
nmap -iL targets.txt -oX out.xml — targets from a file, XML output
ndiff old.xml new.xml — compare two scans
:::

## Port states

| State | Meaning |
|---|---|
| open | A service answers |
| closed | The host answered, no service on that port |
| filtered | No answer or an ICMP unreachable: a firewall drops the probe |
| open, filtered (shown together) | Nmap cannot tell which of the two (common with UDP) |

## Useful blue-team checks

- Monthly `-sV` scan of server ranges, compared with `ndiff`: new open ports show up.
- `ssl-enum-ciphers` on every HTTPS service: find TLS 1.0, 1.1 and weak ciphers.
- `smb-protocols` on all Windows servers: confirm SMBv1 is gone.
- RDP (3389), SMB (445), WinRM (5985, 5986) and SSH (22) open from user networks to servers are worth questioning.

## Pitfalls

- `-T5` and high `--max-rate` lose packets on slow links: ports show filtered when they are open.
- A scan through a firewall shows what the firewall lets through, not what runs on the host.
- UDP scans are slow by nature; scan only the ports you care about.

## Related scripts and tools

- Script [Get-ClxNetConnections](../scripts/get-clxnetconnections.html): what a Windows server listens on, from the inside.
- [Port lookup](../tools/port-lookup.html) and [Common ports](../tools/ports.html).
- [tcpdump and tshark](tshark-tcpdump.html) to see what happens on the wire.
