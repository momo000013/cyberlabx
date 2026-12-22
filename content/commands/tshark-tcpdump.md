---
title: "tcpdump and tshark"
summary: "Capture and read network traffic from the command line: tcpdump on Linux and appliances, tshark (Wireshark CLI) on Windows and Linux, capture filters, display filters, ring buffers, and pktmon on Windows without installing anything."
tldr: "Capture filters (BPF, like 'host 10.10.1.20 and port 443') decide what is recorded; display filters (Wireshark syntax, like 'tls.handshake') decide what you look at. Capture to a file with -w and open it in Wireshark. On Windows, pktmon is built in when you cannot install Npcap."
verified: 2026-12-22
sources:
  - {title: "tcpdump · man page", url: "https://www.tcpdump.org/manpages/tcpdump.1.html"}
  - {title: "pcap-filter · capture filter syntax", url: "https://www.tcpdump.org/manpages/pcap-filter.7.html"}
  - {title: "Wireshark · tshark manual", url: "https://www.wireshark.org/docs/man-pages/tshark.html"}
  - {title: "Wireshark · Display filter reference", url: "https://www.wireshark.org/docs/dfref/"}
  - {title: "Microsoft Learn · pktmon", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/pktmon"}
---

## Before you start

- You need: root (Linux) or admin rights, tcpdump or Wireshark/tshark installed. On Windows tshark needs Npcap.
- Good to know: a capture can contain passwords, cookies and personal data. Capture only what you need, keep files short-lived and store them like sensitive data.

## Commands

:::cards
## tcpdump
tcpdump -D — list interfaces
tcpdump -i eth0 -nn host 10.10.1.20 — traffic to or from a host, no name or port resolution
tcpdump -i eth0 -nn port 53 — DNS traffic
tcpdump -i eth0 -nn 'tcp[tcpflags] & (tcp-syn|tcp-rst) != 0' — only SYN and RST packets (connection attempts and refusals)
tcpdump -i eth0 -nn -w /tmp/cap.pcap host 10.10.1.20 and port 443 — write to a file for Wireshark
tcpdump -i eth0 -w /tmp/ring.pcap -C 100 -W 10 — ring buffer: 10 files of about 100 MB
tcpdump -nn -r /tmp/cap.pcap — read a file
## tshark
tshark -D — list interfaces
tshark -i 1 -f "host 10.10.1.20" -w C:\Temp\cap.pcapng — capture with a capture filter
tshark -i 1 -a duration:60 -w C:\Temp\cap.pcapng — stop after 60 seconds
tshark -r cap.pcapng -Y "dns.flags.rcode != 0" — DNS errors in a file
tshark -r cap.pcapng -Y "tls.handshake.type == 1" -T fields -e ip.dst -e tls.handshake.extensions_server_name — TLS Client Hello with server names (SNI)
tshark -r cap.pcapng -q -z conv,tcp — TCP conversations summary
tshark -r cap.pcapng -q -z io,phs — protocol hierarchy
## pktmon (Windows, built in)
pktmon filter add -i 10.10.1.20 -p 443 — filter on IP and port
pktmon start --capture --pkt-size 0 -f C:\Temp\cap.etl — start capturing full packets
pktmon stop — stop
pktmon etl2pcap C:\Temp\cap.etl -o C:\Temp\cap.pcapng — convert for Wireshark
pktmon filter remove — clear filters
:::

## Capture filter vs display filter

| | Capture filter (BPF) | Display filter (Wireshark) |
|---|---|---|
| Used by | tcpdump `expression`, tshark `-f` | tshark `-Y`, Wireshark filter bar |
| When | While capturing: packets not matching are never saved | After: only hides packets |
| Example host | `host 10.10.1.20` | `ip.addr == 10.10.1.20` |
| Example port | `tcp port 443` | `tcp.port == 443` |
| Example subnet | `net 10.10.1.0/24` | `ip.addr == 10.10.1.0/24` |

## Useful display filters

| Filter | Shows |
|---|---|
| `tcp.analysis.retransmission` | Retransmissions (loss, congestion) |
| `tcp.flags.reset == 1` | Resets (refused or killed connections) |
| `tcp.analysis.zero_window` | Receiver cannot keep up |
| `dns.flags.rcode == 3` | NXDOMAIN answers |
| `kerberos.error_code` | Kerberos errors |
| `smb2.nt_status != 0` | SMB errors |
| `http.response.code >= 400` | HTTP errors (cleartext HTTP only) |

## Pitfalls

- Capturing on the host with TCP offload enabled shows huge or bad-checksum packets: that is the NIC doing the work, not an error.
- On a switch you only see your own traffic and broadcasts. To see another host, capture on that host or use a mirror (SPAN) port.
- Without a capture filter on a busy server the file grows very fast. Use filters and ring buffers.

## Related scripts and tools

- [Network troubleshooting](../troubleshoot/network-troubleshooting.html) and [Nmap](nmap.html).
- [TCP vs UDP](../learn/tcp-vs-udp.html) to read what you capture.
