---
title: "Windows troubleshooting"
summary: "A toolkit for slow, crashing or broken Windows machines: events, Reliability Monitor, resource tools, system file repair, boot and update problems."
tldr: "Start with what changed and what the logs say (Event Viewer, Reliability Monitor). For performance use Resource Monitor and Process Explorer. For corruption run DISM then SFC. For update failures check the servicing logs. Change one thing at a time."
verified: 2026-12-21
sources:
  - {title: "Microsoft Support · Use the System File Checker tool (DISM, then SFC)", url: "https://support.microsoft.com/help/929833"}
  - {title: "Microsoft Learn · Repair a Windows image (DISM)", url: "https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/repair-a-windows-image"}
  - {title: "Microsoft Learn · Sysinternals", url: "https://learn.microsoft.com/en-us/sysinternals/"}
  - {title: "Microsoft Learn · chkdsk", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/chkdsk"}
---

## Before you start

- You need: Local administrator rights and an elevated prompt.
- Good to know: Information commands only read; repair commands change system files and may need a restart. Back up first.

## Where to look first

| Tool | Open with | Shows |
|---|---|---|
| Event Viewer | `eventvwr.msc` | System and Application errors around the time of the problem |
| Reliability Monitor | `perfmon /rel` | Timeline of crashes, failed updates, installs |
| Resource Monitor | `resmon` | CPU, disk, network, memory per process |
| Task Manager | `Ctrl+Shift+Esc` | Quick view, startup apps |
| Process Explorer | Sysinternals | Process tree, DLLs, handles, signatures |
| Autoruns | Sysinternals | Everything that starts automatically (also malware) |

## Repair commands (admin prompt)

```powershell run
DISM /Online /Cleanup-Image /RestoreHealth
```

```powershell run
sfc /scannow
```

Run **DISM first** (repairs the component store), then **SFC** (repairs system files from that store). Log: `C:\Windows\Logs\CBS\CBS.log`.

:::cards
## System info
systeminfo — OS, boot time, hotfixes, memory
Get-ComputerInfo | Select-Object OsName, OsVersion, OsLastBootUpTime — PowerShell
msinfo32 — full hardware and drivers view
## Disk
chkdsk C: /scan — online scan of the volume
Get-PhysicalDisk | Select-Object FriendlyName, HealthStatus, OperationalStatus — disk health
## Updates
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 10 — last updates
Get-WindowsUpdateLog — builds a readable WindowsUpdate.log on the desktop
## Boot and crashes
bcdedit /enum — boot configuration
Get-WinEvent -FilterHashtable @{LogName='System'; Id=41,6008,1001} -MaxEvents 10 — unexpected shutdowns and bugchecks
:::

## Common situations

| Symptom | Look at |
|---|---|
| Slow logon | GPO processing (`gpresult /h`), DNS settings, profile size |
| Random freezes | Disk health, drivers, Reliability Monitor |
| Blue screen | Event 1001 (BugCheck), minidump in `C:\Windows\Minidump` |
| Update stuck or failing | DISM + SFC, free disk space, CBS log |
| High CPU by one service | Process Explorer → which svchost hosts which service |

Related: [Windows CMD commands](../commands/windows-cmd.html) · [Stopped automatic services script](../scripts/get-clxstoppedautoservices.html)
