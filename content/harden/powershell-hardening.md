---
title: "PowerShell hardening and logging"
summary: "Make PowerShell visible and harder to abuse: script block, module and transcription logging, protected event logging, removal of version 2.0, App Control with Constrained Language mode, and Just Enough Administration."
tldr: "Turn on script block logging (event 4104) and transcription, and forward them. Execution policy is not a security boundary: use App Control for Business to restrict code and JEA to restrict administrators."
verified: 2026-12-23
attack: [T1059.001]
sources:
  - {title: "Microsoft Learn · about_Logging (Windows PowerShell 5.1)", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logging?view=powershell-5.1"}
  - {title: "Microsoft Learn · about_Group_Policy_Settings", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_group_policy_settings?view=powershell-5.1"}
  - {title: "Microsoft Learn · about_Logging_Windows (PowerShell 7)", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logging_windows?view=powershell-7.6"}
  - {title: "Microsoft Learn · about_Execution_Policies", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-7.6"}
  - {title: "Microsoft Learn · How App Control for Business works with PowerShell", url: "https://learn.microsoft.com/en-us/powershell/scripting/security/app-control/how-app-control-works?view=powershell-7.6"}
  - {title: "Microsoft Learn · PowerShell security features", url: "https://learn.microsoft.com/en-us/powershell/scripting/security/security-features?view=powershell-7.6"}
  - {title: "Microsoft Learn · JEA session configurations", url: "https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/jea/session-configurations?view=powershell-7.4"}
  - {title: "Microsoft Support · PowerShell 2.0 removal from Windows", url: "https://support.microsoft.com/en-us/topic/powershell-2-0-removal-from-windows-fe6d1edc-2ed2-4c33-b297-afe82a64200a"}
---

## Before you start

- You need: Group Policy or Intune rights, and somewhere to send the logs (SIEM or event collector).
- Good to know: logs can contain passwords typed in scripts. Restrict who reads them, or use protected event logging.

## Logging

Group Policy: `Administrative Templates > Windows Components > Windows PowerShell`.

| Setting | What you get | Where |
|---|---|---|
| Turn on PowerShell Script Block Logging | The code that ran | Event `4104`, `Microsoft-Windows-PowerShell/Operational` |
| Turn on Module Logging | Commands and parameters per module (`*` for all) | Event `4103`, same log |
| Turn on PowerShell Transcription | A text record of each session | Files in the output directory |

Set an `OutputDirectory` for transcripts that users can write to but not browse; by default they go to each user's Documents folder. The invocation start and stop logging option is very noisy.

**PowerShell 7 is configured separately**: its own policies under `Administrative Templates\PowerShell Core` (they can reuse the Windows PowerShell setting) and its own log, `PowerShellCore/Operational`.

```powershell run
Get-ItemProperty 'HKLM:\Software\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging' -ErrorAction SilentlyContinue
Get-WinEvent -FilterHashtable @{LogName='Microsoft-Windows-PowerShell/Operational'; Id=4104} -MaxEvents 20
```

**Protected event logging** (`Windows Components > Event Logging > Enable Protected Event Logging`) encrypts sensitive log content with a document encryption certificate. Only the public key goes on the machines; decrypt on the analysis host with `Unprotect-CmsMessage`.

## PowerShell 2.0

Version 2.0 has none of the protections above. Microsoft removed it from Windows 11 24H2 (from August 2025) and Windows Server 2025 (from September 2025). On older systems, check and remove it:

```powershell run
Get-WindowsOptionalFeature -Online -FeatureName MicrosoftWindowsPowerShellV2
Get-WindowsFeature PowerShell-V2
```

The first command is for client editions, the second for servers.

## Execution policy

It is not a security boundary: a user can paste the content of a script into the console. It still prevents accidents. Setting **Turn on Script Execution** to "Allow only signed scripts" (`AllSigned`) by GPO overrides every other scope. Check with `Get-ExecutionPolicy -List`.

## Restrict what can run: App Control

With an enforced App Control for Business policy, interactive PowerShell runs in **Constrained Language** mode, and scripts allowed by the policy keep Full Language. Check the mode of a session:

```powershell run
$ExecutionContext.SessionState.LanguageMode
```

Constrained Language only protects you together with application control: deploy the policy in audit mode first.

Since version 5.1 on Windows 10 and later, script blocks are also passed to AMSI, so keep an AMSI-capable antivirus running.

## Restrict the administrators: JEA

Just Enough Administration publishes a remoting endpoint where users can run only the commands of their role.

```powershell extract
New-PSSessionConfigurationFile -SessionType RestrictedRemoteServer -Path .\Helpdesk.pssc
Test-PSSessionConfigurationFile -Path .\Helpdesk.pssc
Register-PSSessionConfiguration -Name Helpdesk -Path .\Helpdesk.pssc
```

Before registering, edit the file: `RunAsVirtualAccount`, `RoleDefinitions` (which group gets which role capability) and `TranscriptDirectory`, which standard users must not be able to access. Registering restarts WinRM and cuts current remote sessions.

## Pitfalls

- Logging that stays on the local machine is lost when an attacker clears it: forward it.
- A JEA role that allows a command able to start programs or edit arbitrary files gives the user back full control.
- `-ExecutionPolicy Bypass` in a scheduled task is normal for some tools: judge it with the script block log, not alone.

## Related

- [Windows Event IDs that matter](event-ids.html), [Keep passwords out of scripts](script-credentials.html) and [PowerShell essentials](../commands/powershell-essentials.html).
