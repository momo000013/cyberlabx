---
title: "WSUS: secure and keep it lean"
summary: "Secure a Windows Server Update Services server: patch CVE-2025-59287, use HTTPS on 8531, protect client settings and keep the database and IIS application pool healthy. WSUS is deprecated."
tldr: "Make sure the October 2025 out-of-band fix (or a later cumulative update) is installed, serve clients over HTTPS, limit ports 8530/8531 to managed networks, and clean up monthly. Plan a replacement: WSUS is deprecated."
verified: 2026-12-23
attack: [T1072, T1557]
sources:
  - {title: "Microsoft Learn · Windows Server Update Services overview", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-server-update-services/get-started/windows-server-update-services-wsus"}
  - {title: "Microsoft Learn · Features removed or no longer developed in Windows Server", url: "https://learn.microsoft.com/en-us/windows-server/get-started/removed-deprecated-features-windows-server"}
  - {title: "Microsoft Security Response Center · CVE-2025-59287", url: "https://msrc.microsoft.com/update-guide/en-US/vulnerability/CVE-2025-59287"}
  - {title: "Microsoft Learn · Configure WSUS", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-server-update-services/deploy/2-configure-wsus"}
  - {title: "Microsoft Learn · Update Policy CSP", url: "https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-update"}
  - {title: "Microsoft Learn · WSUS best practices", url: "https://learn.microsoft.com/en-us/troubleshoot/mem/configmgr/update-management/windows-server-update-services-best-practices"}
  - {title: "Microsoft Learn · WSUS maintenance guide", url: "https://learn.microsoft.com/en-us/troubleshoot/mem/configmgr/update-management/wsus-maintenance-guide"}
---

## Before you start

- You need: administrator rights on the WSUS server, a server certificate for its FQDN, a backup of the SUSDB database, and Group Policy rights.
- Good to know: WSUS is deprecated: no new features, but it stays supported with security and quality updates. Microsoft says Windows Server 2028 removes the role. Start planning what replaces it.

## 1. Patch the server

`CVE-2025-59287` is a critical (CVSS 9.8) remote code execution in WSUS that needs no authentication. Microsoft released an out-of-band fix on 23 October 2025. Only servers with the WSUS role enabled are affected.

| Windows Server | Out-of-band update |
|---|---|
| 2016 | KB5070882 |
| 2019 | KB5070883 |
| 2022 | KB5070884 |
| 2025 | KB5070881 |

A later cumulative update also covers it: check your installed updates. Until patched, Microsoft's workaround is to disable the role or block inbound 8530 and 8531 on the host firewall, which stops WSUS working.

## 2. Use HTTPS

1. Bind the certificate to the WSUS web site in IIS (8531; with custom ports, HTTPS is the HTTP port plus one).
2. Require SSL **only** on these virtual directories: `SimpleAuthWebService`, `DSSAuthWebService`, `ServerSyncWebService`, `APIremoting30`, `ClientWebService`. Not on the whole site.
3. Tell WSUS its name:

```powershell run
& "C:\Program Files\Update Services\Tools\wsusutil.exe" configuressl CLX-WSUS01.cyberlabx.lab
```

4. Point clients to the HTTPS address. GPO `Windows components > Windows Update`, **Specify intranet Microsoft update service location**: `https://CLX-WSUS01.cyberlabx.lab:8531` in both boxes. Clients must trust the issuing CA.

In the same policy, keep the proxy behaviour for update detection at "system proxy only": allowing a fallback to the user proxy is not secure.

## 3. Limit access

Good practice, on top of the vendor steps: allow 8530/8531 only from your managed networks, keep the content folder readable by administrators only, and do not expose WSUS to the internet.

## 4. Keep it lean

Superseded updates kept too long are the main cause of performance problems. Settings Microsoft recommends for the IIS application pool `WsusPool`:

| Setting | Recommended |
|---|---|
| Queue length | 2000 |
| Idle time-out (minutes) | 0 |
| Ping enabled | False |
| Private memory limit (KB) | 0 (unlimited) |
| Regular time interval (minutes) | 0 |

```powershell run
# Preview only: remove -WhatIf to clean up
Get-WsusServer | Invoke-WsusServerCleanup -CleanupObsoleteUpdates -CleanupObsoleteComputers -CleanupUnneededContentFiles -CompressUpdates -DeclineExpiredUpdates -DeclineSupersededUpdates -WhatIf
```

On a server that was never cleaned, run the options one at a time, starting with unused updates and revisions, and expect hours. Then reindex SUSDB with Microsoft's script.

## Check

:::cards
## Server
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 10 — last updates installed
Get-WsusServer — connect to the local WSUS and show its name and port
## Client
reg query HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate /s — WUServer, WUStatusServer, UseWUServer
:::

## Pitfalls

- Declining superseded updates immediately can remove one that a late server still needs: keep an exclusion period, for example 60 days.
- Changing the port, name or TLS needs clients and downstream servers to be updated at the same time.
- A WSUS database on a remote SQL Server needs encrypted connections and Extended Protection.

## Related

- Script [Get-ClxPatchStatus](../scripts/get-clxpatchstatus.html): pending reboots, last update and the update source of each server.
- [Windows Update errors](../troubleshoot/windows-update-errors.html) and [From CVE to verified fix](cve-to-verified-fix.html).
