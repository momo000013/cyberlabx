---
title: "Remote Desktop Services architecture"
summary: "The Remote Desktop Services roles and how they fit together: session hosts, connection broker, gateway, web access and licensing, session collections, user profiles (UPD and FSLogix) and high availability."
tldr: "Users reach RDS through the Gateway (HTTPS 443) and Web Access, the Connection Broker sends them to a Session Host in a collection, and the License Server hands out CALs. Plan profiles (FSLogix), at least two hosts per collection, and the broker in high availability for anything critical."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Remote Desktop Services overview", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/remote-desktop-services-overview"}
  - {title: "Microsoft Learn · Remote Desktop Services roles", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/desktop-hosting-logical-architecture"}
  - {title: "Microsoft Learn · RD Connection Broker high availability", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/rds-connection-broker-cluster"}
  - {title: "Microsoft Learn · License your RDS deployment with client access licenses", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/rds-client-access-license"}
  - {title: "Microsoft Learn · FSLogix overview", url: "https://learn.microsoft.com/en-us/fslogix/overview-what-is-fslogix"}
---

![RDS roles: Gateway, Web Access, Broker, Session Hosts, Licensing](../img/rds-roles.svg)

## The roles

| Role | Job | Notes |
|---|---|---|
| RD Session Host | Runs the user sessions (desktops and RemoteApp programs) | The servers that carry the load. Group them in collections |
| RD Connection Broker | Sends users to a host, reconnects them to their existing session, balances load | Stores state in a database; can be made highly available with SQL |
| RD Gateway | Tunnels RDP inside HTTPS (443) from the internet | Put it in the DMZ; add MFA (for example NPS extension) |
| RD Web Access | Web page and feed (`/RDWeb`) listing the published desktops and apps | Often on the same server as the Gateway |
| RD Licensing | Issues RDS CALs (per user or per device) | Activate it; hosts need to reach it |
| RD Virtualization Host | Hosts VDI virtual machines on Hyper-V | Only for VM-based desktops |

## Collections

- A **session collection** is a set of session hosts with the same applications and settings: who can connect, idle and disconnect timeouts, profile settings.
- **Desktop collection**: users get a full desktop. **RemoteApp collection**: users get single application windows.
- Keep all hosts of a collection identical (same apps, same patches), so it does not matter which host a user lands on.

## Profiles

| Option | How it works | Use |
|---|---|---|
| User profile disks (UPD) | One VHDX per user on a share, mounted at logon | Built in, limited, tied to one collection |
| FSLogix profile containers | One VHDX per user, profile redirected into it | Recommended by Microsoft for RDS and Azure Virtual Desktop |
| Roaming profiles | Copy the profile at logon and logoff | Slow with large profiles; avoid for RDS |

## High availability

- Two or more session hosts per collection.
- Connection Broker HA: two brokers with a SQL Server database and a DNS round robin name.
- Two gateways behind a load balancer, with the same certificate.
- License server: two servers with CALs split between them, both listed on the hosts.

## Commands

:::cards
## Deployment
Get-RDServer -ConnectionBroker CLX-RDCB01 — servers and roles
Get-RDSessionCollection -ConnectionBroker CLX-RDCB01 — collections
Get-RDRemoteApp -CollectionName "Apps" -ConnectionBroker CLX-RDCB01 — published applications
Get-RDDeploymentGatewayConfiguration -ConnectionBroker CLX-RDCB01 — gateway settings
## Maintenance
Set-RDSessionHost -SessionHost CLX-RDS01 -NewConnectionAllowed No -ConnectionBroker CLX-RDCB01 — drain a host
Get-RDUserSession -ConnectionBroker CLX-RDCB01 — sessions still open
Set-RDSessionHost -SessionHost CLX-RDS01 -NewConnectionAllowed Yes -ConnectionBroker CLX-RDCB01 — back in service
:::

## Pitfalls

- Never publish TCP 3389 to the internet. Use the gateway with MFA, or a VPN.
- The certificates of Gateway, Web Access, Broker (publishing and SSO) should use the same public name to avoid warnings.
- Per Device CALs are assigned to devices for a period; Per User CALs are tracked only in an AD domain. Choose before buying.

## Related scripts and tools

- [RDS session problems](../troubleshoot/rds-issues.html).
- Script [Get-ClxRdsSessions](../scripts/get-clxrdssessions.html) and [RDP hardening](../harden/rdp-hardening.html).
