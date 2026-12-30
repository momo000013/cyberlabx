---
title: "Sysmon: deploy and tune"
summary: "Deploy Microsoft Sysmon on Windows servers and workstations, pick and tune a configuration, read the most useful event IDs, forward the log to a SIEM and keep it updated."
tldr: "Sysmon is a free Sysinternals driver and service that writes detailed process, network, file and registry events to its own event log. Start from a community configuration, tune out the noise of your own software, deploy it the same way everywhere, and forward Microsoft-Windows-Sysmon/Operational to your SIEM."
verified: 2026-12-22
attack: [T1059, T1055, T1003.001]
sources:
  - {title: "Microsoft Learn · Sysmon", url: "https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon"}
  - {title: "Sysmon community guide (TrustedSec)", url: "https://github.com/trustedsec/SysmonCommunityGuide"}
  - {title: "SwiftOnSecurity · sysmon-config", url: "https://github.com/SwiftOnSecurity/sysmon-config"}
  - {title: "Olaf Hartong · sysmon-modular", url: "https://github.com/olafhartong/sysmon-modular"}
  - {title: "Microsoft Learn · Windows Event Forwarding", url: "https://learn.microsoft.com/en-us/windows/security/operating-system-security/device-management/use-windows-event-forwarding-to-assist-in-intrusion-detection"}
---

## Before you start

- You need: admin rights on the machines, the Sysmon binaries from Microsoft (Sysinternals) and a configuration XML file.
- Good to know: installing and updating the configuration changes what is logged and can raise CPU or log volume. Test the configuration on a few machines first.

## Install and manage

:::cards
## Install
sysmon64 -accepteula -i sysmonconfig.xml — install the service and driver with a configuration
sysmon64 -c — show the active configuration
sysmon64 -c sysmonconfig.xml — load a new configuration (no reinstall)
sysmon64 -u — uninstall
## Check
Get-Service Sysmon64 — service running?
Get-WinEvent -LogName Microsoft-Windows-Sysmon/Operational -MaxEvents 20 — last Sysmon events
(Get-Item C:\Windows\Sysmon64.exe).VersionInfo.FileVersion — installed version
wevtutil gl Microsoft-Windows-Sysmon/Operational — log size and retention
wevtutil sl Microsoft-Windows-Sysmon/Operational /ms:1073741824 — set the log to 1 GB
:::

## The events that matter most

| ID | Event | Why it helps |
|---|---|---|
| 1 | Process creation, with full command line, hashes and parent | The base of most detections |
| 3 | Network connection | Which process talks to which IP and port |
| 7 | Image loaded (DLL) | DLL side-loading; noisy, filter hard |
| 8 | CreateRemoteThread | Code injection |
| 10 | Process access | Credential theft, for example access to `lsass.exe` |
| 11 | File created | Payloads dropped in temp or startup folders |
| 12, 13, 14 | Registry object added, value set, renamed | Persistence in Run keys and services |
| 15 | File stream created | Mark of the Web, alternate data streams |
| 22 | DNS query | Which process resolved which name |
| 23, 26 | File delete archived, file delete logged | Evidence of clean-up or ransomware |
| 25 | Process tampering | Process hollowing and herpaderping |

## Choose a configuration

| Starting point | Style |
|---|---|
| SwiftOnSecurity sysmon-config | One file, well commented, balanced noise |
| sysmon-modular (Olaf Hartong) | Modules mapped to MITRE ATT&CK, you build the file you want |

Then tune: exclude your backup agent, your EDR, your monitoring and your deployment tools by full path and signer, not only by name.

## Deploy

- Group Policy startup script or scheduled task that installs Sysmon if missing and updates the configuration if its hash changed.
- Or your software deployment tool (Intune, SCCM, PDQ ...). Keep the XML in a share only admins can write to.
- Forward the log with Windows Event Forwarding or your SIEM agent; keep a local log size large enough for a few days.

## Pitfalls

- Excluding a whole folder like `C:\Windows\Temp` or a process by name only is what attackers hope for. Exclude narrowly.
- Event ID 7 and 10 without filters can produce millions of events a day.
- Sysmon does not block anything: it records. You still need someone or something reading the events.
- An attacker with admin rights can unload Sysmon; alert on the service stopping and on event 4 (service state changed) and 16 (configuration changed).

## Related scripts and tools

- [Sigma rules](sigma-rules.html): detections written on Sysmon events.
- [Windows event IDs](event-ids.html) and [Attack and detect](attack-detect.html).
