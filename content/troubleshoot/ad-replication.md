---
title: "AD replication problems"
summary: "Find and fix Active Directory replication failures: repadmin and dcdiag checks, the common error codes (8524, 8453, 1722, 8606, 8614), lingering objects and SYSVOL."
tldr: "Start with repadmin /replsummary to see which DC fails and since when. Read the error code: most failures are DNS (8524), RPC or firewall (1722), permissions (8453) or a DC offline longer than the tombstone lifetime (8614). Fix the cause, then force a sync and check again."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Diagnose Active Directory replication failures", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/diagnose-replication-failures"}
  - {title: "Microsoft Learn · repadmin", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-r2-and-2012/cc770963(v=ws.11)"}
  - {title: "Microsoft Learn · Replication error 8524", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/replication-error-8524"}
  - {title: "Microsoft Learn · Replication error 8614", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/replication-error-8614"}
  - {title: "Microsoft Learn · Get-ADReplicationFailure", url: "https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-adreplicationfailure"}
---

## Before you start

- You need: a domain admin account (or delegated rights) and a shell on a domain controller or a machine with RSAT.
- Good to know: every check on this page only reads, except `repadmin /syncall` (starts replication) and the lingering object removal, which changes data.

## Step 1: see the whole forest

:::cards
## Overview
repadmin /replsummary — per DC: largest delta, failures, last error
repadmin /showrepl * /csv > repl.csv — every partner link of every DC, open in Excel
repadmin /showrepl CLX-DC01 — inbound partners of one DC with the last result
repadmin /queue CLX-DC01 — pending inbound replication requests
## PowerShell
Get-ADReplicationFailure -Target cyberlabx.lab -Scope Domain — failures on all DCs of the domain
Get-ADReplicationPartnerMetadata -Target CLX-DC01 -PartnerType Inbound — partners, last success, last result
Get-ADReplicationUpToDatenessVectorTable -Target CLX-DC01 — what each DC has seen from the others
## Health
dcdiag /test:replications /v — replication test on this DC
dcdiag /e /q — all DCs of the forest, errors only
nltest /dsgetdc:cyberlabx.lab — which DC this machine finds
:::

## Step 2: read the error

| Error | Meaning | Usual cause | Fix |
|---|---|---|---|
| 8524 | DSA operation could not continue because of a DNS lookup failure | The DC cannot resolve the partner's CNAME `<guid>._msdcs.<forest>` | DCs use only AD DNS; check `_msdcs` zone, run `ipconfig /registerdns` and restart Netlogon on the partner |
| 1722 | RPC server unavailable | Firewall, partner down, DNS points to the wrong IP | Test TCP 135 and the dynamic RPC range; `Test-NetConnection CLX-DC02 -Port 135` |
| 1256 | Remote system not available | Network path, partner offline | Same checks as 1722 |
| 8453 | Replication access was denied | Missing rights, RODC rules, broken secure channel | Check the partner's computer account and the domain controller groups |
| 5 | Access denied | Clock skew, secure channel, SMB signing mismatch | `w32tm /query /status`, `nltest /sc_verify:cyberlabx.lab` |
| -2146893022 | Target principal name is incorrect | Kerberos ticket for the wrong machine (stale DNS or duplicate IP) | Fix DNS, then `klist purge` on the source DC |
| 8606 | Insufficient attributes to create an object | Lingering objects | See lingering objects below |
| 8614 | Not replicated for longer than the tombstone lifetime | DC offline too long | Do not force it back. Demote or rebuild the DC |

Event **2042** in the Directory Service log says the same as 8614: too long since the last replication with that partner.

## Step 3: force and confirm

```powershell run
repadmin /syncall CLX-DC01 /AdeP
```

`/A` all partitions, `/d` names by DN, `/e` across sites, `/P` push from this DC. Then run `repadmin /replsummary` again: the failure count must go to 0.

## Tombstone lifetime and lingering objects

- The tombstone lifetime is 180 days in forests created on Windows Server 2003 SP1 or later. A DC that did not replicate for longer must not rejoin: deleted objects it still holds would come back.
- Lingering objects are objects that exist on one DC and were deleted everywhere else. Symptoms: error 8606, events 1388 or 1988.
- Find them in advisory mode first, it changes nothing:

```powershell run
repadmin /removelingeringobjects CLX-DC02 <GUID-of-reference-DC> "DC=cyberlabx,DC=lab" /advisory_mode
```

Remove them by running the same command without `/advisory_mode`, only after reading the list.

## SYSVOL (DFS-R)

AD replication and SYSVOL replication are separate. Group Policy can fail even when repadmin is clean.

| Event (DFS Replication log) | Meaning |
|---|---|
| 2213 | Dirty shutdown: replication stopped on that volume until you resume it |
| 4012 | The DC was disconnected longer than `MaxOfflineTimeInDays` (60 by default) and stopped replicating SYSVOL |
| 5002 / 5008 | Cannot reach a partner |

```powershell run
Get-DfsrBacklog -GroupName "Domain System Volume" -FolderName "SYSVOL Share" -SourceComputerName CLX-DC01 -DestinationComputerName CLX-DC02 | Measure-Object
```

## Pitfalls

- A DC with its own IP as only DNS server can isolate itself after a restart. Point each DC to a partner DC first, itself second.
- Restoring a DC from a VM snapshot without VM-GenerationID support causes a USN rollback. Never revert a DC snapshot.
- Replication through a site link follows its schedule. A 3-hour delay between sites can be normal.

## Related scripts and tools

- Script [Get-ClxAdInfrastructure](../scripts/get-clxadinfrastructure.html): FSMO, sites, DCs and replication health on one page.
- [DNS does not resolve](dns-troubleshooting.html): most 8524 errors start there.
