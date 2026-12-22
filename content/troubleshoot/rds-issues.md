---
title: "RDS session problems"
summary: "Troubleshoot Remote Desktop Services: users who cannot connect, licensing errors, black screens, stuck or duplicate sessions, locked user profile disks and slow logons, with the commands and event IDs to check."
tldr: "Find where it fails: connection broker, session host, licensing or the user profile. quser and Get-RDUserSession show the sessions; the LocalSessionManager and RemoteConnectionManager logs show who connected and when. Licensing errors after 120 days mean the grace period ended without a configured license server."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Remote Desktop Services overview", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/remote-desktop-services-overview"}
  - {title: "Microsoft Learn · License your RDS deployment with client access licenses", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/rds-client-access-license"}
  - {title: "Microsoft Learn · General Remote Desktop connection troubleshooting", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/remote/rdp-error-general-troubleshooting"}
  - {title: "Microsoft Learn · quser", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/quser"}
  - {title: "Microsoft Learn · RemoteDesktop PowerShell module", url: "https://learn.microsoft.com/en-us/powershell/module/remotedesktop/"}
---

## Before you start

- You need: admin rights on the session hosts, and on the connection broker for the RemoteDesktop module commands.
- Good to know: listing sessions only reads. `logoff` and `Invoke-RDUserLogoff` close a session and unsaved work is lost.

## Commands

:::cards
## Sessions
quser /server:CLX-RDS01 — sessions on a host with state and idle time
qwinsta /server:CLX-RDS01 — sessions including listeners
logoff 3 /server:CLX-RDS01 — log off session ID 3
Get-RDUserSession -ConnectionBroker CLX-RDCB01 | Format-Table HostServer, UserName, SessionState, CreateTime — all sessions of the deployment
Invoke-RDUserLogoff -HostServer CLX-RDS01 -UnifiedSessionID 3 -Force — log off from the broker
## Deployment
Get-RDServer -ConnectionBroker CLX-RDCB01 — servers and roles
Get-RDSessionCollection -ConnectionBroker CLX-RDCB01 — collections
Get-RDSessionHost -CollectionName "Desktops" -ConnectionBroker CLX-RDCB01 — hosts and whether they accept new connections
Get-RDLicenseConfiguration -ConnectionBroker CLX-RDCB01 — license mode and license servers
## Connection test
Test-NetConnection CLX-RDS01 -Port 3389 — RDP port reachable?
Test-NetConnection rdgw.cyberlabx.lab -Port 443 — gateway reachable?
:::

## Event logs

| Log | Event | Meaning |
|---|---|---|
| TerminalServices-RemoteConnectionManager / Operational | 1149 | Network authentication succeeded (before logon) |
| TerminalServices-LocalSessionManager / Operational | 21 | Logon succeeded |
| | 23 | Logoff |
| | 24 | Session disconnected |
| | 25 | Session reconnected |
| TerminalServices-Licensing (on the license server) | | License issuing and errors |
| User Profile Service / Operational | | Profile load errors, locked profile |

## Symptoms and fixes

| Symptom | Cause | Fix |
|---|---|---|
| "No Remote Desktop License Servers available" | Grace period (120 days) ended, or the host cannot reach the license server | Set license mode and server in the deployment or by GPO; check the license server is activated |
| User gets a temporary profile | User profile disk or FSLogix container still attached to another host | Find and close the old session; check the share for a locked VHDX |
| Black screen after logon | Explorer or the shell does not start, profile slow to load, display driver | Wait, then `Ctrl+Alt+End` > Task Manager; check the profile and GPO processing time |
| Session reconnects to a dead host | Stale session in the broker database | Log the session off from the broker; check host health |
| User cannot connect, others can | Not in *Remote Desktop Users* or the collection user group; NLA with expired password | Check group membership; let the user change the password first |
| Logon takes minutes | Group Policy, large profile, login scripts | See [GPO not applying](gpo-not-applying.html) and the slow logon script below |
| "CredSSP encryption oracle remediation" | Client and server at different patch levels | Patch both sides; do not lower the policy |

## Pitfalls

- Per Device and Per User CALs are not interchangeable: the license mode set on the hosts must match the CALs installed.
- Draining a host (`-NewConnectionAllowed No`) stops new logons but keeps existing sessions. Use it before maintenance.
- Session hosts on different patch levels inside one collection give users different behaviour. Keep them identical.

## Related scripts and tools

- Script [Get-ClxRdsSessions](../scripts/get-clxrdssessions.html): sessions on all hosts with state and idle time.
- Script [Get-ClxRdpSessionHistory](../scripts/get-clxrdpsessionhistory.html): logon, logoff and reconnect history from events 21 to 25.
- Script [Get-ClxSlowLogons](../scripts/get-clxslowlogons.html): slow Group Policy processing at logon.
- [RDP hardening](../harden/rdp-hardening.html) and [Remote Desktop Services architecture](../learn/rds-architecture.html).
