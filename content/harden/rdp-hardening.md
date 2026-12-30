---
title: "RDP hardening"
summary: "How to make Remote Desktop safe: never exposed to the internet, NLA, gateway and MFA, restricted users, lockout, logging and monitoring."
tldr: "Never publish RDP (3389) to the internet - it is one of the most common ransomware entry points. Reach it through a VPN or RD Gateway with MFA, require NLA, limit who may log on, enforce lockout, and watch logon events."
verified: 2026-12-21
attack: [T1021.001, T1133, T1110]
sources:
  - {title: "Microsoft Learn · Remote Desktop Services security", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/rds-plan-access-from-anywhere"}
  - {title: "Microsoft Learn · Appendix L, Events to Monitor", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/appendix-l--events-to-monitor"}
  - {title: "CISA · Stop Ransomware guide", url: "https://www.cisa.gov/stopransomware/ransomware-guide"}
---

## Before you start

- You need: Local administrator rights on the server, and another way in if RDP is cut.
- Good to know: The checks only read; the checklist changes access. Test with a second session before closing the first.

## Checklist

| Measure | How |
|---|---|
| Not on the internet | No port forward to 3389. Use VPN with MFA or RD Gateway with MFA |
| Network Level Authentication | Required (System Properties > Remote > "Allow connections only from computers running Remote Desktop with NLA") |
| Who may connect | Only a dedicated group in "Remote Desktop Users", never "Domain Users" |
| Admins | Restricted Admin mode or Remote Credential Guard for admin sessions |
| Lockout | Account lockout policy against brute force |
| Firewall | Allow 3389 only from admin subnets / jump hosts |
| TLS | Valid certificate on servers and gateway, old TLS versions disabled |
| Clipboard / drives | Disable drive and clipboard redirection where not needed |
| Idle sessions | Disconnect and log off idle sessions by GPO |

## Check

:::cards
## Is RDP enabled and NLA required?
Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name fDenyTSConnections — 0 = RDP enabled
(Get-CimInstance -Namespace root\cimv2\TerminalServices -ClassName Win32_TSGeneralSetting).UserAuthenticationRequired — 1 = NLA required
## Who may log on
Get-LocalGroupMember -SID S-1-5-32-555 — members of Remote Desktop Users
## Who is connected
qwinsta /server:CLX-SRV01 — sessions on a server
:::

## Logs to watch

| Event | Log | Meaning |
|---|---|---|
| 4624 type 10 | Security | Successful RDP logon |
| 4625 type 10 | Security | Failed RDP logon (brute force if many) |
| 1149 | TerminalServices-RemoteConnectionManager/Operational | User authenticated for RDP (shows source IP) |
| 21, 24, 25 | TerminalServices-LocalSessionManager/Operational | Session logon, disconnect, reconnect |

Related: [Windows Event IDs](event-ids.html) · [Ports table](../tools/ports.html)
