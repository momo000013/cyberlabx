---
title: "Exchange on-premises architecture"
summary: "Exchange Server roles, client access and transport, Database Availability Groups, versions and support status, and the daily health checks."
tldr: "Modern Exchange has a Mailbox role (client access, transport, databases) and an optional Edge Transport role in the DMZ. High availability comes from a DAG with database copies on several servers. Exchange Server SE is the only supported on-premises version since Exchange 2016/2019 left support on 14 October 2025."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Exchange Server architecture", url: "https://learn.microsoft.com/en-us/exchange/architecture/architecture"}
  - {title: "Microsoft Learn · Database availability groups", url: "https://learn.microsoft.com/en-us/exchange/high-availability/database-availability-groups/database-availability-groups"}
  - {title: "Exchange Team Blog · Exchange Server SE is now available (1 July 2025)", url: "https://techcommunity.microsoft.com/blog/exchange/exchange-server-subscription-edition-se-is-now-available/4424924"}
  - {title: "Exchange Team Blog · Support for Exchange 2016 and 2019 ends (14 October 2025)", url: "https://techcommunity.microsoft.com/blog/exchange/support-for-exchange-server-2016-and-exchange-server-2019-ends/4461192"}
  - {title: "Microsoft Learn · Exchange Server build numbers", url: "https://learn.microsoft.com/en-us/exchange/new-features/build-numbers-and-release-dates"}
---

## Roles

| Role | Does | Where |
|---|---|---|
| Mailbox | Client access services (OWA, ECP, EWS, ActiveSync, MAPI over HTTP, Autodiscover), transport, mailbox databases | Internal network |
| Edge Transport (optional) | Inbound/outbound internet mail, anti-spam, not domain-joined | DMZ |

Clients always connect to the **front-end** services of a Mailbox server, which proxy to the server holding the active copy of the mailbox.

## High availability: DAG

- A **Database Availability Group** is a set of Mailbox servers (up to 16) that keep **copies** of the same databases.
- One copy is **active**, the others **passive**, kept up to date by log shipping.
- If a server fails, another copy becomes active automatically.
- A **witness** (file share or cloud) breaks ties so the cluster keeps quorum.
- Put a **load balancer** in front of the client access namespaces (`mail.cyberlabx.lab`, `autodiscover.cyberlabx.lab`).

## Versions and support

| Version | Status |
|---|---|
| Exchange Server SE | Released 1 July 2025. Modern lifecycle: supported as long as you stay current |
| Exchange 2019 / 2016 | End of support 14 October 2025: no more public security updates |
| Exchange 2013 and older | Long out of support |

Check your build against the official [build numbers list](https://learn.microsoft.com/en-us/exchange/new-features/build-numbers-and-release-dates).

## Daily checks

:::cards
## Servers
Get-ExchangeServer | Select-Object Name, AdminDisplayVersion — version of each server
Test-ServiceHealth — required services
Get-ServerComponentState CLX-EX01 | Where-Object State -ne Active — components not active
## DAG
Get-MailboxDatabaseCopyStatus * — copy and queue health
Test-ReplicationHealth — DAG replication checks
## Transport
Get-Queue — queues, look for growing message counts
:::

## Security essentials

- Apply every **Security Update** quickly: Exchange is one of the most attacked server products.
- Run Microsoft's [HealthChecker](https://microsoft.github.io/CSS-Exchange/Diagnostics/HealthChecker/) after each update.
- Do not expose **ECP / Exchange admin center** to the internet.
- Enable **Extended Protection** and keep **AMSI** integration on.
- Monitor for new **inbox forwarding rules** and unknown **mailbox permissions**: [forwarding audit](../scripts/get-clxmailforwardingaudit.html), [permission audit](../scripts/get-clxmailboxpermissionaudit.html).
