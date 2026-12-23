---
title: "DFIR: collect evidence on a Windows server"
summary: "First collection on a suspected compromised Windows server: isolate without powering off, collect volatile data first, export event logs, hash everything and keep a chain of custody."
tldr: "Isolate from the network but do not switch off. Capture what disappears first, write results to another drive, hash every file and record who did what and when. Do not clean anything yet."
verified: 2026-12-23
sources:
  - {title: "RFC 3227 · Guidelines for Evidence Collection and Archiving", url: "https://www.rfc-editor.org/rfc/rfc3227.html"}
  - {title: "NIST SP 800-86 · Forensic techniques in incident response", url: "https://nvlpubs.nist.gov/nistpubs/legacy/sp/nistspecialpublication800-86.pdf"}
  - {title: "CISA · StopRansomware Guide", url: "https://www.cisa.gov/stopransomware/ransomware-guide"}
  - {title: "Microsoft Learn · wevtutil", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/wevtutil"}
  - {title: "Microsoft Learn · Win32_Process", url: "https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-process"}
  - {title: "Microsoft Learn · Get-NetTCPConnection", url: "https://learn.microsoft.com/en-us/powershell/module/nettcpip/get-nettcpconnection?view=windowsserver2025-ps"}
  - {title: "Microsoft Learn · Get-FileHash", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/get-filehash?view=powershell-5.1"}
  - {title: "Microsoft Sysinternals · Autoruns", url: "https://learn.microsoft.com/en-us/sysinternals/downloads/autoruns"}
---

## Before you start

- You need: an incident owner, an elevated 64-bit PowerShell, a separate drive or share for the results, and tools on trusted media.
- Good to know: every command you run changes the system a little. Run only what you need and write down each one.

<div class="callout warn"><b>Do not power off, reboot, clean or "fix".</b> Memory is lost at shutdown. Isolate the server from the network instead; switch it off only if you cannot disconnect it. If a legal case is possible, involve specialists before touching it.</div>

## Order

Collect the most volatile data first. RFC 3227 starts with memory and process data, then temporary files, disk, remote logs and archives. NIST SP 800-86 suggests, for volatile data: network connections, login sessions, memory, processes, open files, network configuration, time.

If your team can capture memory or snapshot the virtual machine **with memory**, do it before the commands below.

## Collect

```powershell extract
# E: is your external evidence drive
$out = "E:\evidence\CLX-SRV01"; New-Item -ItemType Directory -Path $out -Force | Out-Null
Start-Transcript -Path "$out\session.txt"
Get-Date -Format o; [System.TimeZoneInfo]::Local.Id
Get-NetTCPConnection | Select-Object LocalAddress, LocalPort, RemoteAddress, RemotePort, State, OwningProcess, CreationTime | Export-Csv "$out\tcp.csv" -NoTypeInformation
quser | Out-File "$out\sessions.txt"
Get-CimInstance Win32_Process | Select-Object ProcessId, ParentProcessId, Name, ExecutablePath, CommandLine, CreationDate | Export-Csv "$out\processes.csv" -NoTypeInformation
ipconfig /all | Out-File "$out\ipconfig.txt"; arp -a | Out-File "$out\arp.txt"; route print | Out-File "$out\routes.txt"
Get-CimInstance Win32_Service | Select-Object Name, State, StartMode, StartName, PathName | Export-Csv "$out\services.csv" -NoTypeInformation
Get-ScheduledTask | Select-Object TaskPath, TaskName, State, @{n='Run';e={$_.Actions.Execute}} | Export-Csv "$out\tasks.csv" -NoTypeInformation
Get-LocalGroupMember -SID S-1-5-32-544 | Export-Csv "$out\admins.csv" -NoTypeInformation
Stop-Transcript
```

Process IDs are reused: check that a parent was created before its child.

## Logs

```powershell run
wevtutil epl Security E:\evidence\CLX-SRV01\Security.evtx
wevtutil epl System E:\evidence\CLX-SRV01\System.evtx
wevtutil epl "Microsoft-Windows-PowerShell/Operational" E:\evidence\CLX-SRV01\PowerShell.evtx
```

Export also Application, Sysmon and the Task Scheduler and Terminal Services logs if present. Never clear a log.

## Autostart entries

Autoruns has a command-line version, `autorunsc`. Useful options: `-a *` (all locations), `-c` (CSV), `-h` (hashes), `-s` (verify signatures), `-t` (UTC timestamps), and `*` as last argument for all user profiles. Do **not** use the VirusTotal option with `s` (`-vs`) on a case: it uploads files.

## Hash and record

```powershell run
Get-ChildItem E:\evidence\CLX-SRV01 -File | Get-FileHash -Algorithm SHA256 | Export-Csv E:\evidence\CLX-SRV01-hashes.csv -NoTypeInformation
```

Keep a chain of custody: what was collected, when, by whom, with which tool and command, where it is stored and every hand-over. Analyse copies, not originals.

## Pitfalls

- Saving results on the affected disk overwrites deleted data.
- Tools already on a compromised server may lie: prefer trusted copies.
- Telling the whole company by mail can warn the attacker: use another channel.

## Related scripts and tools

- Scripts [Get-ClxNetConnections](../scripts/get-clxnetconnections.html), [Get-ClxLogonEvents](../scripts/get-clxlogonevents.html) and [Get-ClxScheduledTaskReport](../scripts/get-clxscheduledtaskreport.html).
- [Incident response first steps](incident-first-steps.html) and [Windows Event IDs that matter](event-ids.html).
