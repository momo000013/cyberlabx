---
title: "Exchange mail stuck in queues"
summary: "Find why mail sits in Exchange Server queues: Get-Queue and Get-Message, last error codes, DNS and connector problems, back pressure, poison messages and safe retry or removal."
tldr: "Get-Queue shows which queue grows and its LastError. Fix the cause (DNS, smart host, firewall, disk space), then Retry-Queue. Back pressure events 15004 and later mean the server itself refuses mail because a resource is low. Remove messages only after reading them."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Queues and messages in queues in Exchange Server", url: "https://learn.microsoft.com/en-us/exchange/mail-flow/queues/queues"}
  - {title: "Microsoft Learn · Get-Queue", url: "https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-queue"}
  - {title: "Microsoft Learn · Retry-Queue", url: "https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/retry-queue"}
  - {title: "Microsoft Learn · Get-Message", url: "https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-message"}
  - {title: "Microsoft Learn · Understanding back pressure", url: "https://learn.microsoft.com/en-us/exchange/mail-flow/back-pressure"}
---

## Before you start

- You need: the Exchange Management Shell.
- Good to know: `Get-Queue` and `Get-Message` only read. `Retry-Queue` retries delivery. `Remove-Message` deletes mail: export or read first.

## Commands

:::cards
## Look
Get-Queue — all queues on this server, with message count and status
Get-Queue | Where-Object MessageCount -gt 0 | Format-Table Identity, DeliveryType, Status, MessageCount, NextHopDomain, LastError -AutoSize — only queues with mail
Get-TransportService | Get-Queue | Where-Object MessageCount -gt 10 — all servers, queues over 10
Get-Message -Queue "CLX-EX01\3" | Format-Table FromAddress, Subject, Status, LastError — messages of one queue
Get-QueueDigest -Server CLX-EX01 — summary across servers (Exchange 2013 and later)
## Act
Retry-Queue -Identity "CLX-EX01\3" — try delivery now
Retry-Queue -Identity "CLX-EX01\3" -Resubmit $true — send back to categorisation (after a connector change)
Suspend-Message -Identity "CLX-EX01\3\1234" — hold one message
Resume-Message -Identity "CLX-EX01\3\1234" — release it
Remove-Message -Identity "CLX-EX01\3\1234" -WithNDR $false — delete one message without a bounce
## Server
Get-TransportService CLX-EX01 | Format-List MessageExpirationTimeout, MessageRetryInterval — how long mail stays before an NDR
Get-ExchangeDiagnosticInfo -Server CLX-EX01 -Process EdgeTransport -Component ResourceThrottling — back pressure state
:::

## Read LastError

| LastError contains | Cause | Fix |
|---|---|---|
| `451 4.4.0 DNS query failed` | The server cannot resolve MX records | Check the DNS servers of the Exchange server and outbound DNS |
| `451 4.4.0 Primary target IP address responded with: 421 4.4.2 Connection dropped` or a timeout | Remote server or firewall drops the session | Test TCP 25 to the target, check the firewall and any SMTP inspection |
| `4.4.7 Message expired` | The message stayed longer than `MessageExpirationTimeout` (2 days by default) | Fix the cause; the sender already received an NDR |
| `550 5.7.x` from the remote side | Rejected by the receiver (SPF, reputation, relay) | Read the full text; check SPF and the sending IP on block lists |
| `Smart host ... not reachable` | Send connector smart host down or wrong | `Get-SendConnector | fl SmartHosts`, test the port |
| Queue `Retry`, no error, internal next hop | Other Exchange server or DAG member unreachable | Check the Transport services on that server |

## Special queues

| Queue | Meaning |
|---|---|
| Submission | Mail waiting for categorisation. A growing Submission queue means the categoriser is blocked (often AD or back pressure) |
| Unreachable | No route to the destination: connector or address space missing |
| Poison message | Messages that crashed the transport service. Do not resubmit them blindly |
| Shadow redundancy | Copies kept until the next hop confirms delivery. Normal |

## Back pressure

The transport service watches disk space, memory and queue database usage. When a resource goes above its threshold it first delays, then refuses new mail.

- Events **15004** to **15007** (source MSExchangeTransport) in the Application log say which resource changed state.
- The most common cause is low free space on the drive that holds the queue database (`Queue` folder under `TransportRoles\data`).
- Free space or move the queue database, then restart the transport service if it does not recover on its own.

## Pitfalls

- `Remove-Message -WithNDR $true` sends a bounce to the sender. On spam or a mail loop, use `$false`.
- After changing a send connector, mail already routed keeps the old route: use `Retry-Queue -Resubmit $true`.
- A mail loop shows as the same subject many times in one queue. Find the rule or forwarding that causes it before removing anything.

## Related scripts and tools

- Script [Search-ClxMessageTracking](../scripts/search-clxmessagetracking.html): follow one message through all servers.
- Script [Test-ClxExchangeHealth](../scripts/test-clxexchangehealth.html): queues are part of the morning check.
- [Mail does not arrive](mail-troubleshooting.html) and [Mail flow](../learn/mail-flow.html).
