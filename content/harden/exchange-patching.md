---
title: "Exchange Server: check and apply a security update"
summary: "Procedure from a new CVE to a verified server: find the exact build, check if it is affected, apply the security update, and verify services afterwards."
tldr: "Get the exact build with HealthChecker or Exsetup.exe (Get-ExchangeServer does not show security updates), compare with the Microsoft build list, install the security update from an elevated prompt, restart, then check build, services and databases again."
verified: 2026-12-22
attack: [T1190]
sources:
  - {title: "Microsoft Learn · Exchange Server build numbers and release dates", url: "https://learn.microsoft.com/en-us/exchange/new-features/build-numbers-and-release-dates"}
  - {title: "Microsoft · Exchange Health Checker", url: "https://aka.ms/ExchangeHealthChecker"}
  - {title: "Microsoft Learn · Planning and deployment for Exchange Server", url: "https://learn.microsoft.com/en-us/exchange/plan-and-deploy/plan-and-deploy"}
  - {title: "Microsoft Learn · Manage database availability groups", url: "https://learn.microsoft.com/en-us/exchange/high-availability/manage-ha/manage-dags"}
  - {title: "Microsoft Security Response Center · Update Guide", url: "https://msrc.microsoft.com/update-guide"}
---

## Before you start

- You need: Exchange administrator and local administrator rights, a tested backup and a maintenance window.
- Good to know: Steps 1, 2 and 6 only check; steps 4 and 5 and the DAG commands change the server.

## 1. Find the installed build

The recommended method is Microsoft's HealthChecker script: it shows the build and the security update installed.

```powershell run
.\HealthChecker.ps1 -Server CLX-EX01
Get-Command Exsetup.exe | ForEach-Object { $_.FileVersionInfo }
```

`Get-ExchangeServer | Format-List Name,Edition,AdminDisplayVersion` shows the Cumulative Update only, **not** the security updates.

## 2. Is it affected?

1. Open the CVE in the [MSRC Update Guide](https://msrc.microsoft.com/update-guide) and read the affected versions and the KB number.
2. Compare your build with the [Microsoft build list](https://learn.microsoft.com/en-us/exchange/new-features/build-numbers-and-release-dates).
3. If the CVE is exploited ([CISA KEV](https://www.cisa.gov/known-exploited-vulnerabilities-catalog) or [ExploitWatch](https://exploitwatch.net)), treat it as urgent and follow any mitigation Microsoft gives.

## 3. Prepare

- A tested backup of Active Directory and of the Exchange server.
- Check that the server is on a Cumulative Update that the security update supports.
- In a DAG, take the member out of service first, from the Exchange scripts folder:

```powershell run
Set-ServerComponentState CLX-EX01 -Component HubTransport -State Draining -Requester Maintenance
.\StartDagServerMaintenance.ps1 -ServerName CLX-EX01 -MoveComment Maintenance -PauseClusterNode
Redirect-Message -Server CLX-EX01 -Target CLX-EX02.cyberlabx.lab
Set-ServerComponentState CLX-EX01 -Component ServerWideOffline -State Inactive -Requester Maintenance
```

## 4. Install

Run the security update from an **elevated** command prompt, then restart the server.

## 5. Return to service (DAG)

```powershell run
Set-ServerComponentState CLX-EX01 -Component ServerWideOffline -State Active -Requester Maintenance
.\StopDagServerMaintenance.ps1 -ServerName CLX-EX01
Set-ServerComponentState CLX-EX01 -Component HubTransport -State Active -Requester Maintenance
```

## 6. Verify

```powershell run
.\HealthChecker.ps1 -Server CLX-EX01
Test-ServiceHealth CLX-EX01
Get-MailboxDatabaseCopyStatus -Server CLX-EX01
Get-ServerComponentState CLX-EX01
```

For a full morning check, use [Test-ClxExchangeHealth](../scripts/test-clxexchangehealth.html).

## 7. Detection

A security update closes the hole, it does not clean a server that was already attacked. Read the detection guidance published with the CVE, and review HealthChecker's output, IIS logs and unexpected files or accounts. See [first steps in an incident](incident-first-steps.html).

See also [Exchange architecture](../learn/exchange-architecture.html) and [Exchange Management Shell](../commands/exchange-shell.html).
