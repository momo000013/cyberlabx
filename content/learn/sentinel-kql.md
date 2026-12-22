---
title: "Microsoft Sentinel and KQL basics"
summary: "How data reaches Sentinel, how rules work, and how to read a KQL query."
tldr: "Data connectors fill tables in a Log Analytics workspace; analytics rules run KQL queries on them and raise incidents. Filter by time first, then filter, summarise and sort."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Common KQL tasks for Sentinel", url: "https://learn.microsoft.com/en-us/kusto/query/tutorials/common-tasks-microsoft-sentinel"}
  - {title: "Microsoft Learn · Tables and connectors", url: "https://learn.microsoft.com/en-us/azure/sentinel/sentinel-tables-connectors-reference"}
  - {title: "Microsoft Learn · Entra ID connector", url: "https://learn.microsoft.com/en-us/azure/sentinel/connect-azure-active-directory"}
---

## How it fits together

| Step | Object |
|---|---|
| Collect | Data connector (Entra ID, Azure activity, firewalls…) |
| Store | Table in a Log Analytics workspace (`SigninLogs`, `CommonSecurityLog`…) |
| Detect | Analytics rule: a KQL query on a schedule |
| Handle | Incident |

Ingesting Entra ID **sign-in** logs requires Entra ID P1 or P2.

## A first query

```text
SigninLogs
| where TimeGenerated > ago(7d)
| summarize Attempts = count(), Failed = countif(ResultType != 0) by AppDisplayName
| top 10 by Failed
```

Read it top to bottom: take the table, keep 7 days, count per application, keep the ten with most failures.

## Pitfalls

- Filter on `TimeGenerated` early: it makes queries faster.
- Check connector health: a silent table looks like a quiet day.
- Retention and ingestion cost depend on the table tier.
