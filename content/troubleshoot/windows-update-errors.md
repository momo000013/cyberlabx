---
title: "Windows Update errors"
summary: "Fix Windows Update failures on servers and clients: the common error codes, component store repair with DISM and SFC, the logs to read, WSUS checks and resetting the update cache."
tldr: "Look up the error code, then read the CBS and Windows Update logs. Most failures are network or proxy (0x80072EFD, 0x80072EFE), component store corruption (0x800f081f, 0x800f0831, 0x80073701) or a pending restart. Repair the store with DISM /RestoreHealth, then SFC, then retry."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Windows Update common errors and mitigation", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-client/installing-updates-features-roles/common-windows-update-errors"}
  - {title: "Microsoft Learn · Repair a Windows image (DISM)", url: "https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image"}
  - {title: "Microsoft Learn · sfc", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/sfc"}
  - {title: "Microsoft Learn · Get-WindowsUpdateLog", url: "https://learn.microsoft.com/en-us/powershell/module/windowsupdate/get-windowsupdatelog"}
  - {title: "Microsoft Learn · Windows Update log files", url: "https://learn.microsoft.com/en-us/windows/deployment/update/windows-update-logs"}
---

## Before you start

- You need: an elevated PowerShell or command prompt on the machine.
- Good to know: DISM and SFC repair system files; plan a restart. Renaming the SoftwareDistribution folder deletes the update history shown in Settings, not the installed updates.

## Commands

:::cards
## Logs
Get-WindowsUpdateLog -LogPath C:\Temp\WindowsUpdate.log — build a readable Windows Update log
notepad C:\Windows\Logs\CBS\CBS.log — servicing (install) log
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 10 — last installed updates
Get-WinEvent -LogName System -MaxEvents 50 | Where-Object ProviderName -match 'WindowsUpdateClient' — recent update events
## Repair
DISM /Online /Cleanup-Image /ScanHealth — check the component store (only reads)
DISM /Online /Cleanup-Image /RestoreHealth — repair it from Windows Update
DISM /Online /Cleanup-Image /RestoreHealth /Source:WIM:D:\sources\install.wim:1 /LimitAccess — repair from install media (same version and edition)
sfc /scannow — check and repair protected system files, after DISM
## State
Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired' — restart pending?
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' — WSUS server set by policy (WUServer)
Get-Service wuauserv, bits, cryptsvc, TrustedInstaller — services needed by updates
:::

## Common error codes

| Code | Meaning | What to do |
|---|---|---|
| 0x80072EFD, 0x80072EFE, 0x80D02002 | Timeout or connection closed | Proxy or firewall blocks Microsoft or WSUS URLs. Test the connection from the machine |
| 0x80244007 | SOAP fault while scanning a WSUS server | Check the WSUS server (IIS, the WsusPool application pool) |
| 0x80070422 | The Windows Update service is disabled | Set `wuauserv` back to Manual and start it |
| 0x800f081f | Source files not found | Run DISM /RestoreHealth, with a `/Source` if the machine cannot reach Windows Update |
| 0x800f0831 | Component store corrupted | DISM /RestoreHealth, then retry |
| 0x80073701 | Referenced assembly missing | Component store corruption: DISM /RestoreHealth |
| 0x80070570 | File corrupted and unreadable | DISM /RestoreHealth; check the disk |
| 0x80070005 | Access denied | Permissions changed on system folders or registry keys, or security software blocks |
| 0x80070BC9 | A restart is needed to roll back changes | Restart, then retry |
| 0x80242014 | Post-restart operation still in progress | Restart again and let it finish |
| 0x800f0821, 0x800F0920 | Servicing timeout or hang detected | Often slow disk or security software; retry, read CBS.log |

## Reset the update cache

Last resort, after DISM and SFC.

```powershell danger
Stop-Service wuauserv, bits, cryptsvc -Force
Rename-Item C:\Windows\SoftwareDistribution SoftwareDistribution.old
Rename-Item C:\Windows\System32\catroot2 catroot2.old
Start-Service cryptsvc, bits, wuauserv
```

## WSUS clients

- `WUServer` and `WUStatusServer` in the policy key must point to the right server and port (8530 HTTP, 8531 HTTPS by default).
- The client must be in a WSUS computer group that has the updates approved.
- A cloned machine with the same `SusClientId` shows up as one machine in WSUS. Delete the `SusClientId` value under `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate` and restart the service.

## Pitfalls

- The DISM `/Source` must be the same Windows version, build and edition. A wrong source gives 0x800f081f again.
- Low free space on C: makes cumulative updates fail late in the install. Keep several GB free.
- Do not delete `C:\Windows\WinSxS` by hand. Use `DISM /Online /Cleanup-Image /StartComponentCleanup`.

## Related scripts and tools

- Script [Get-ClxPatchStatus](../scripts/get-clxpatchstatus.html): last update date and pending restart on many servers.
- [Windows troubleshooting](windows-troubleshooting.html).
