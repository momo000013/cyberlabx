---
title: "TCP vs UDP"
summary: "The two transport protocols of IP networks, how they differ, and how to test each one."
tldr: "TCP sets up a connection and guarantees ordered, complete delivery. UDP just sends datagrams, with no connection, no retransmission and no ordering. A closed TCP port answers; a filtered UDP port usually stays silent."
verified: 2026-12-21
sources:
  - {title: "RFC 9293 · Transmission Control Protocol (TCP)", url: "https://www.rfc-editor.org/rfc/rfc9293"}
  - {title: "RFC 768 · User Datagram Protocol", url: "https://www.rfc-editor.org/rfc/rfc768"}
  - {title: "Microsoft Learn · Test-NetConnection", url: "https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection"}
  - {title: "Microsoft Learn · Get-NetUDPEndpoint", url: "https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-netudpendpoint"}
  - {title: "man7.org · ss(8)", url: "https://man7.org/linux/man-pages/man8/ss.8.html"}
---

## How it works

![tcp handshake diagram](../img/tcp-handshake.svg)


| | TCP | UDP |
|---|---|---|
| Connection | Yes, 3-way handshake (SYN, SYN-ACK, ACK) | No |
| Delivery | Guaranteed, lost segments are resent | Best effort, nothing is resent |
| Order | Kept (sequence numbers) | Not kept |
| Flow control | Yes (window) | No |
| Header | 20 bytes minimum | 8 bytes |
| Typical use | HTTPS, SMTP, SSH, RDP, SMB | DNS queries, DHCP, NTP, Syslog, VoIP, streaming |

TCP trades speed for reliability. UDP leaves reliability to the application, which is why it suits short queries (DNS) and real-time traffic (voice), where a late packet is worthless anyway.

Some services use both: DNS uses UDP 53 for normal queries and TCP 53 for large answers and zone transfers.

## Commands

:::cards
## Test a TCP port
Test-NetConnection CLX-SRV01 -Port 443 — PowerShell, checks TCP only
nc -zv CLX-SRV01 443 — Linux, netcat
## List listening ports
Get-NetTCPConnection -State Listen — Windows, TCP
Get-NetUDPEndpoint — Windows, UDP
ss -tulpn — Linux, TCP and UDP with process
## Who owns a port
netstat -ano | findstr :443 — Windows, last column is the PID
ss -tlnp 'sport = :443' — Linux
:::

`Test-NetConnection -Port` tests TCP only. There is no built-in one-line UDP test on Windows: with no handshake, a UDP port that gets no answer can be open, filtered or closed.

```powershell run
Test-NetConnection -ComputerName CLX-DC01 -Port 389 -InformationLevel Detailed
```

Look at `TcpTestSucceeded`: `True` means the TCP handshake worked.

## Pitfalls

- A firewall rule for TCP 53 does not open UDP 53. Always state the protocol in rules and tickets.
- "Port open" on UDP from a scanner often means "no answer", not "open".
- NAT and firewalls keep TCP state from the handshake, but UDP state only from a timer: long silences break UDP flows first.
