---
title: "Sophos Firewall hardening"
summary: "Hardening a Sophos Firewall (XG / XGS) following Sophos's own best practices: firmware and hotfixes, device access, MFA, admin roles, portals, protection features and alerts."
tldr: "Keep firmware current with automatic hotfixes on, expose no admin service on the WAN, restrict LAN admin access to trusted IPs, use MFA and role-based admin profiles, disable the User Portal on the WAN, manage remotely through Sophos Central or ZTNA, and turn on alerts."
verified: 2026-12-21
sources:
  - {title: "Sophos · Sophos Firewall hardening best practices", url: "https://www.sophos.com/en-us/blog/sophos-firewall-hardening-best-practices"}
  - {title: "Sophos Community · Hardening the Sophos Firewall", url: "https://community.sophos.com/b/security-blog/posts/hardening-the-sophos-firewall"}
  - {title: "Sophos Docs · Device access (local service ACL)", url: "https://docs.sophos.com/nsg/sophos-firewall/21.0/Help/en-us/webhelp/onlinehelp/AdministratorHelp/Administration/DeviceAccess/index.html"}
  - {title: "Sophos Docs · One-time password (MFA)", url: "https://docs.sophos.com/nsg/sophos-firewall/21.0/Help/en-us/webhelp/onlinehelp/AdministratorHelp/Authentication/OneTimePassword/index.html"}
---

## Before you start

- You need: A firewall administrator account and a recent backup of the configuration.
- Good to know: Checks only read; checklist items change access and filtering. Scan only public addresses you own or may test.

## Checklist

| # | Measure | Where (web admin) |
|---|---|---|
| 1 | Latest firmware, **automatic hotfix installation** enabled | Backup & firmware > Firmware |
| 2 | **No admin service on the WAN zone** (HTTPS, SSH) | Administration > Device access |
| 3 | Admin access from the LAN only from **trusted IPs / management network** | Administration > Device access (local service ACL exceptions) |
| 4 | Remote management through **Sophos Central** or **ZTNA**, not WAN admin | Central |
| 5 | **MFA (OTP)** for admins and VPN users, strong passwords | Authentication > One-time password |
| 6 | **Sign-in security**: lockout after failed logins, CAPTCHA | Administration > Admin and user settings |
| 7 | **Role-based admin profiles**: least privilege per admin | Profiles > Device access |
| 8 | **User Portal disabled on the WAN**; VPN portal only enabled when needed | Administration > Device access |
| 9 | Change the default **admin** password; use named admin accounts | Authentication > Users |
| 10 | **Alerts and notifications** (email / Central) for admin logins, firmware, threats | Administration > Notification settings |
| 11 | Protection on rules: **IPS**, **TLS inspection** where possible, **web and app control**, geo-blocking if relevant | Rules and policies |
| 12 | Regular **configuration backups**, stored off the device | Backup & firmware > Backup & restore |

## Why it matters

Firewalls and VPN gateways from every vendor are prime targets: attackers scan the internet for exposed admin pages and portals within hours of a new flaw. The fewer services you expose, the fewer of those flaws reach you.

## Check from the console

:::cards
## Device Console
system diagnostics show version-info — current firmware
system appliance_access show — appliance access state
## From outside (authorised scan of your own WAN IP)
nmap -Pn -p 22,443,4444,8443 198.51.100.10 — no admin port should answer
:::

Ports differ by configuration (web admin often on 4444): scan your real ports from an external host.

Related: [Sophos Firewall console](../commands/sophos-xgs-cli.html) · [How a VPN works](../learn/vpn.html)
