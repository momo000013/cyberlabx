---
title: "Ports and protocols table"
summary: "The TCP and UDP ports every admin meets, what uses them, and the risk if they are exposed."
tldr: "Ports 0-1023 are well-known, 1024-49151 registered, 49152-65535 dynamic. Never expose admin ports (RDP 3389, SMB 445, SSH 22, databases) directly to the internet - put them behind a VPN."
verified: 2026-12-21
sources:
  - {title: "IANA · Service Name and Transport Protocol Port Number Registry", url: "https://www.iana.org/assignments/service-names-port-numbers/service-names-port-numbers.xhtml"}
  - {title: "RFC 6335 · IANA procedures for port numbers", url: "https://www.rfc-editor.org/rfc/rfc6335"}
  - {title: "Microsoft Learn · Service overview and network port requirements for Windows", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/service-overview-and-network-port-requirements"}
---

## The table

| Port | Proto | Service | Notes and risk if exposed |
|---|---|---|---|
| 20, 21 | TCP | FTP | Clear text. Replace with SFTP/FTPS |
| 22 | TCP | SSH, SFTP, SCP | Brute-forced all day: keys only, no root login |
| 23 | TCP | Telnet | Clear text. Disable everywhere |
| 25 | TCP | SMTP (server to server) | Open relay = spam source. Only your mail gateway |
| 53 | UDP/TCP | DNS | Open resolver = DDoS amplifier |
| 67, 68 | UDP | DHCP server, client | LAN only |
| 69 | UDP | TFTP | No authentication. Lab and PXE only |
| 80 | TCP | HTTP | Redirect to 443 |
| 88 | TCP/UDP | Kerberos | Domain controllers only |
| 110 | TCP | POP3 | Clear text. Prefer 995 or disable |
| 123 | UDP | NTP | Time is critical for Kerberos and logs |
| 135 | TCP | MS RPC endpoint mapper | Never on the internet |
| 137-139 | UDP/TCP | NetBIOS | Legacy, disable if possible |
| 143 | TCP | IMAP | Clear text. Prefer 993 |
| 161, 162 | UDP | SNMP, SNMP traps | v1/v2c communities are clear text: use SNMPv3 |
| 389 | TCP/UDP | LDAP | Clear text binds. Prefer LDAPS or signing |
| 443 | TCP (UDP for QUIC) | HTTPS | The one port you publish |
| 445 | TCP | SMB | Worm and ransomware favourite. Never on the internet |
| 465, 587 | TCP | SMTP submission (TLS) | Client mail sending, authenticated |
| 500, 4500 | UDP | IKE, IPsec NAT-T | Site-to-site and remote VPN |
| 514 | UDP | Syslog | Clear text, spoofable. TLS syslog uses 6514 |
| 636 | TCP | LDAPS | LDAP over TLS |
| 993, 995 | TCP | IMAPS, POP3S | Mail over TLS |
| 1194 | UDP | OpenVPN | Default port |
| 1433 | TCP | Microsoft SQL Server | Never on the internet |
| 1812, 1813 | UDP | RADIUS auth, accounting | Wi-Fi 802.1X, VPN |
| 3268, 3269 | TCP | AD Global Catalog (LDAP, LDAPS) | Domain controllers |
| 3306 | TCP | MySQL / MariaDB | Never on the internet |
| 3389 | TCP/UDP | RDP | Top initial access vector. VPN or RD Gateway only |
| 5060, 5061 | UDP/TCP | SIP, SIP over TLS | VoIP |
| 5432 | TCP | PostgreSQL | Never on the internet |
| 5985, 5986 | TCP | WinRM HTTP, HTTPS | PowerShell remoting. Internal admin network only |
| 6443 | TCP | Kubernetes API | Restrict to admins |
| 8080, 8443 | TCP | Alternative HTTP/HTTPS | Often admin consoles: check what listens |
| 9100 | TCP | Raw printing (JetDirect) | Printers, LAN only |
| 51820 | UDP | WireGuard | Default port |
| 49152-65535 | TCP | Windows dynamic RPC range | Needed between servers and DCs |

## Find what listens

:::cards
## Windows
Get-NetTCPConnection -State Listen — listening TCP ports
netstat -abno — ports with process (admin prompt)
## Linux
ss -tulpn — TCP and UDP with process
lsof -i :443 — who uses port 443
## From outside
nmap -sS -p- CLX-SRV01 — all TCP ports (authorised scans only)
nmap -sU --top-ports 50 CLX-SRV01 — common UDP ports
:::

## Pitfalls

- A port number says what *usually* runs there, not what *really* runs. Check the process.
- Changing SSH to port 2222 reduces log noise, it is not security.
- Shodan and Censys scan the whole internet continuously: anything you expose is found within hours.

Related: [TCP vs UDP](../learn/tcp-vs-udp.html) · [Test-ClxTcpPorts.ps1](../scripts/test-clxtcpports.html) · [clx-listening-ports.sh](../scripts/clx-listening-ports.html)
