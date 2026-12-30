---
title: "Windows time synchronisation problems"
summary: "Find out where a Windows clock gets its time and why it is wrong: the domain hierarchy, the PDC emulator, w32tm checks, the NtpServer and Type settings, Group Policy and UDP 123."
tldr: "Run w32tm /query /status and w32tm /query /source on the machine with the wrong clock. A domain member must follow the domain hierarchy (Type NT5DS). Only the PDC emulator of the forest root domain should use an outside source. Kerberos tolerates 5 minutes of difference by default, so a bigger gap breaks sign-in."
verified: 2026-12-30
sources:
  - {title: "Microsoft Learn · Windows Time service tools and settings", url: "https://learn.microsoft.com/en-us/windows-server/networking/windows-time-service/windows-time-service-tools-and-settings"}
  - {title: "Microsoft Learn · How the Windows Time service works", url: "https://learn.microsoft.com/en-us/windows-server/networking/windows-time-service/how-the-windows-time-service-works"}
  - {title: "Microsoft Learn · Windows Time service (W32Time)", url: "https://learn.microsoft.com/en-us/windows-server/networking/windows-time-service/windows-time-service-top"}
  - {title: "Microsoft Learn · Windows Time for traceability (event log)", url: "https://learn.microsoft.com/en-us/windows-server/networking/windows-time-service/windows-time-for-traceability"}
  - {title: "Microsoft Learn · Maximum tolerance for computer clock synchronization", url: "https://learn.microsoft.com/en-us/windows/security/threat-protection/security-policy-settings/maximum-tolerance-for-computer-clock-synchronization"}
  - {title: "Microsoft Learn · Get-ADDomain", url: "https://learn.microsoft.com/en-us/powershell/module/activedirectory/get-addomain"}
---

![Windows time synchronisation: who gets time from whom](../img/time-sync.svg)

## Before you start

- You need: a command prompt as administrator on the affected machine. Remote queries need Domain Admins membership.
- Good to know: the checks below only read. `w32tm /config` and `w32tm /resync` change settings or force a new sync, so read the step first.
- Good to know: W32Time uses UDP port 123 (NTP). A firewall that blocks it breaks the sync.

## Step 1: where does this machine get its time?

A domain member follows the domain hierarchy: a member asks a domain controller, a domain controller asks the PDC emulator, and the PDC emulator of the forest root domain asks an outside source. Time packets from inside the forest are signed with the Kerberos session key, so they are authenticated. A manual peer outside the forest is not authenticated.

:::cards
## Read the state
w32tm /query /source — where this machine takes its time from
w32tm /query /status — source, stratum, last successful sync, offset
w32tm /query /peers — the peers and their state
w32tm /query /configuration — the settings in use and where each one comes from
w32tm /tz — the time zone settings
## Measure
w32tm /stripchart /computer:CLX-DC01 /samples:5 /dataonly — offset against another machine, 5 samples
w32tm /monitor /domain:cyberlabx.lab — check the domain controllers of the domain
## Find the PDC emulator
(Get-ADDomain).PDCEmulator — the DC that holds the PDC emulator role
:::

Read the result like this:

| `w32tm /query /source` shows | Meaning |
|---|---|
| A domain controller name | Normal for a domain member |
| A name that says local clock or free-running clock | No source reachable: the machine trusts its own clock (the exact text depends on the version) |
| A DNS name or an IP address | A manual peer is set (on a member this is wrong, see step 3) |
| `VM IC Time Synchronization Provider` | The hypervisor gives the time, not the domain |

## Step 2: look at the time service log

Event Viewer > Applications and Services Logs > Microsoft > Windows > Time-Service > Operational. This log is enabled by default on Windows 10 version 1703 or later and Windows Server 2016 version 1709 or later. Event 257 is logged when W32Time starts and event 258 when it stops. The first events after a boot show which sources were configured.

```powershell run
Get-WinEvent -LogName "Microsoft-Windows-Time-Service/Operational" -MaxEvents 30 | Select-Object TimeCreated, Id, Message | Format-List
```

## Step 3: common causes

| Symptom | Cause | Fix |
|---|---|---|
| Clock is minutes off, Kerberos errors, sign-in fails | The difference is above the Kerberos limit (5 minutes by default) | Fix the time first, then sign in again. See [Kerberos errors](kerberos-troubleshooting.html) |
| `w32tm /query /source` shows a local clock, not a server | No reachable source | Check DNS, network and UDP 123 to the domain controller. Then `w32tm /resync /rediscover` |
| Domain member has a manual peer | Someone ran `w32tm /config /manualpeerlist` on a member, or a GPO sets it | Back to the hierarchy: `w32tm /config /syncfromflags:domhier /update` and remove the GPO setting |
| Whole domain is wrong, all machines agree | The PDC emulator of the forest root has no or a wrong outside source | Fix the source on that DC (below) |
| Setting in the registry is ignored | The *Configure Windows NTP Client* policy overrides the registry value `NtpServer` | Read the real values with `w32tm /query /configuration` |
| Only one site is wrong | UDP 123 blocked between that site and its DC, or the DC is down | Test with `w32tm /stripchart` against the DC |
| Changes do not apply | The service did not read the new settings | `w32tm /config ... /update`, or restart the service |
| Offset is above the correction limit | W32Time logs an event instead of correcting when the offset is above `MaxPosPhaseCorrection` or `MaxNegPhaseCorrection` (defaults: always correct on members, 48 hours on domain controllers) | Set the clock by hand once, then let W32Time follow |

## Fix: forest root PDC emulator

Run this on the PDC emulator of the forest root domain only. It sets the outside sources and marks the server as reliable. Use three or more servers when you can (Microsoft's advice for Windows Server 2016 and later). The flag `0x8` means *client*.

```text extract
w32tm /config /manualpeerlist:"ntp1.cyberlabx.lab,0x8 ntp2.cyberlabx.lab,0x8 ntp3.cyberlabx.lab,0x8" /syncfromflags:manual /reliable:yes /update
Restart-Service w32time
w32tm /resync /rediscover
w32tm /query /status
```

Every other machine goes back to the hierarchy. On a member or a DC that is not the root PDC emulator:

```text extract
w32tm /config /syncfromflags:domhier /update
w32tm /resync /rediscover
```

## Settings worth knowing

| Registry entry (under `HKLM\SYSTEM\CurrentControlSet\Services\W32Time`) | Meaning |
|---|---|
| `Parameters\Type` | `NT5DS` follows the domain hierarchy (default on domain members), `NTP` uses `NtpServer` (default on stand-alone machines), `AllSync` uses both, `NoSync` does not sync |
| `Parameters\NtpServer` | The manual peers, each with flags: `0x1` SpecialInterval, `0x2` UseAsFallbackOnly, `0x4` SymmetricActive, `0x8` Client |
| `Config\AnnounceFlags` | Whether this machine announces itself as a time server |
| `Config\MaxPosPhaseCorrection`, `Config\MaxNegPhaseCorrection` | The largest correction in seconds that the service applies |

## Pitfalls

- A stand-alone PC (not in a domain) uses `time.windows.com` by default. Do not copy that setting to servers in a domain.
- Do not point every domain controller to an outside server. One authoritative source at the top keeps the forest consistent.
- Manual sources are not authenticated. If a machine follows a manual source and its DC follows another, the two can drift apart and Kerberos fails.
- If the hypervisor also sets the guest time, two sources fight each other. Decide on one source for each virtual machine and check it with `w32tm /query /source`.
- Fix the time before anything else. Many other symptoms (failed sign-in, certificate errors, replication problems) are only a result of a wrong clock.

## Related pages

- [Kerberos errors](kerberos-troubleshooting.html): the clock skew case and other ticket problems.
- [Active Directory](../learn/active-directory.html): domain controllers and the PDC emulator role.
- [AD replication problems](ad-replication.html): replication also depends on correct time.
