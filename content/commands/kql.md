---
title: "KQL cheat sheet for security logs"
summary: "The operators you use every day on sign-in and security logs."
tldr: "where, summarize, top, project, join: most hunting queries are a chain of these five."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Common KQL tasks for Sentinel", url: "https://learn.microsoft.com/en-us/kusto/query/tutorials/common-tasks-microsoft-sentinel"}
  - {title: "Microsoft Learn · Sample KQL queries", url: "https://learn.microsoft.com/en-us/azure/sentinel/datalake/kql-sample-queries"}
---

## Before you start

- You need: Read access to a Log Analytics workspace or Microsoft Sentinel that holds the tables used.
- Good to know: Queries only read. Table and column names depend on your data connectors.

:::cards
## Filter
where TimeGenerated > ago(1d) — last 24 hours
where ResultType != 0 — failed sign-ins
where UserPrincipalName has "admin" — word match
take 20 — a sample of rows
## Shape
project TimeGenerated, UserPrincipalName, IPAddress — keep columns
extend Hour = bin(TimeGenerated, 1h) — add a column
sort by TimeGenerated desc — newest first
## Count
summarize count() by IPAddress — rows per value
summarize dcount(UserPrincipalName) by IPAddress — distinct users per IP
top 10 by count_ — largest first
## Combine
let bad = dynamic(["192.0.2.10"]); — reusable list
join kind=inner (OtherTable) on IPAddress — match two tables
union Table1, Table2 — stack tables
:::

## Password spraying (one IP, many accounts)

```text
SigninLogs
| where TimeGenerated > ago(1d) and ResultType != 0
| summarize Users = dcount(UserPrincipalName), Attempts = count() by IPAddress
| where Users >= 10
| sort by Users desc
```

The threshold `10` is an example: tune it to your tenant.
