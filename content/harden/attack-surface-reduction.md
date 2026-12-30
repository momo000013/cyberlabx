---
title: "Defender attack surface reduction rules"
summary: "Roll out Microsoft Defender attack surface reduction (ASR) rules: modes, the three standard protection rules and their GUIDs, audit then block, exclusions and the events to read."
tldr: "Turn on the three standard protection rules in Block, put the others in Audit, read events 1121 and 1122 for a few weeks, add narrow exclusions, then block. Use Add-MpPreference: Set-MpPreference replaces every rule."
verified: 2026-12-23
attack: [T1204.002, T1566.001, T1055]
sources:
  - {title: "Microsoft Learn · ASR rules overview", url: "https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-overview"}
  - {title: "Microsoft Learn · ASR rules reference", url: "https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-reference"}
  - {title: "Microsoft Learn · Configure ASR rules and exclusions", url: "https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-rules-configure"}
  - {title: "Microsoft Learn · ASR events in Windows Event Viewer", url: "https://learn.microsoft.com/en-us/defender-endpoint/attack-surface-reduction-windows-events"}
---

## Before you start

- You need: Microsoft Defender Antivirus as the active antivirus with real-time protection on (passive mode is not enough), and a pilot group of real users.
- Good to know: the rules work without an E5 licence; central reporting needs Defender for Endpoint. Cloud-delivered protection is very important, and some rules depend on it.

## Modes

| Value | PowerShell name | Effect |
|---|---|---|
| 0 | `Disabled` | Off |
| 1 | `Enabled` | Block |
| 2 | `AuditMode` | Log only |
| 5 | `NotConfigured` | Not configured |
| 6 | `Warn` | Block, but the user can unblock (not available for every rule) |

## The three standard protection rules

Microsoft recommends enabling these first.

| Rule | GUID |
|---|---|
| Block abuse of exploited vulnerable signed drivers | `56a863a9-875e-4185-98a7-b882c64b5ce5` |
| Block credential stealing from LSASS | `9e6c4e1f-7d60-472f-ba1a-a39ef669e4b2` |
| Block persistence through WMI event subscription | `e6db77e5-3df2-4cf1-b95a-636979351e5b` |

Notes: the LSASS rule has no Warn mode and is not needed when LSA protection and Credential Guard are both on. Test the WMI rule carefully on machines managed by Configuration Manager.

## Other rules worth auditing

| Rule | GUID |
|---|---|
| Block all Office applications from creating child processes | `d4f940ab-401b-4efc-aadc-ad5f3c50688a` |
| Block Win32 API calls from Office macros | `92e97fa1-2edf-4476-bdd6-9dd0b4dddc7b` |
| Block executable content from email client and webmail | `be9ba2d9-53ea-4cdc-84e5-9b1eeee46550` |
| Block execution of potentially obfuscated scripts | `5beb7efe-fd9a-4556-801d-275e5ffc04cc` |
| Block process creations from PSExec and WMI commands | `d1e49aac-8f56-4280-b9ba-993a6d77406c` |
| Block untrusted and unsigned processes that run from USB | `b2b3f03d-6a65-4f7b-a9c7-1c7ef74a9ba4` |
| Use advanced protection against ransomware | `c1db55ab-c21a-4637-bb3f-a12568109d35` |

Operating system support differs from rule to rule: check the reference before targeting servers.

## Set and check

```powershell run
# Audit one rule without touching the others
Add-MpPreference -AttackSurfaceReductionRules_Ids d4f940ab-401b-4efc-aadc-ad5f3c50688a -AttackSurfaceReductionRules_Actions AuditMode
# Read the configured rules and their modes
(Get-MpPreference).AttackSurfaceReductionRules_Ids
(Get-MpPreference).AttackSurfaceReductionRules_Actions
```

`Add-MpPreference` appends, `Remove-MpPreference` removes the listed rules, and `Set-MpPreference` **overwrites the whole list**.

At scale, use Intune (endpoint security policy) or Group Policy: `Windows components > Microsoft Defender Antivirus > Microsoft Defender Exploit Guard > Attack Surface Reduction` > **Configure Attack Surface Reduction rules** (value name = GUID, value = mode). Managed policy overrides conflicting local settings.

## Read the results

Log `Microsoft-Windows-Windows Defender/Operational`:

| Event | Meaning |
|---|---|
| 1121 | A rule blocked something |
| 1122 | A rule would have blocked (audit) |
| 1129 | The user unblocked in Warn mode |
| 5007 | A setting changed |

```powershell run
Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-Windows Defender/Operational'; Id=1121,1122} -MaxEvents 50 | Select-Object TimeCreated, Id, Message
```

## Exclusions

- `Add-MpPreference -AttackSurfaceReductionOnlyExclusions "C:\Apps\LOB\app.exe"` excludes a path from all ASR rules.
- Per-rule exclusions are set with Group Policy, Intune or the Defender portal. Prefer them: they keep the other rules active for that file.
- Every rule also honours Defender Antivirus process exclusions. Excluded files produce no events, so review exclusions regularly.
- An exclusion takes effect when the application or service next starts.

## Pitfalls

- Going straight to Block on every rule breaks business applications: audit first, over a full monthly cycle.
- Office rules only apply to Office installed under `Program Files`.
- Warn lets a user bypass the rule: do not use it for the standard protection rules.

## Related

- [Microsoft Defender for Endpoint basics](../learn/defender-for-endpoint.html), [Windows Server security baseline](windows-server-baseline.html) and [Ransomware: first 24 hours](ransomware-response.html).
