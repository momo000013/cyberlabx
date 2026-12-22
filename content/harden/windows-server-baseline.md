---
title: "Windows Server security baseline"
summary: "Apply and check a security baseline on Windows Server: Microsoft Security Baselines and the Security Compliance Toolkit, CIS, the settings that matter most (SMB, NTLM, LSA protection, Credential Guard, audit policy, Defender) and how to test before rollout."
tldr: "Start from the Microsoft Security Baseline for your Windows Server version, import it as GPOs in a test OU, compare it with your current settings using Policy Analyzer, fix what breaks, then roll it out by server role. Add a few high-value settings on top: SMB signing, no SMBv1, LSA protection, LAPS, advanced audit policy."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Security baselines", url: "https://learn.microsoft.com/en-us/windows/security/operating-system-security/device-management/windows-security-configuration-framework/windows-security-baselines"}
  - {title: "Microsoft Learn · Security Compliance Toolkit", url: "https://learn.microsoft.com/en-us/windows/security/operating-system-security/device-management/windows-security-configuration-framework/security-compliance-toolkit-10"}
  - {title: "Microsoft Learn · Configure added LSA protection", url: "https://learn.microsoft.com/en-us/windows-server/security/credentials-protection-and-management/configuring-additional-lsa-protection"}
  - {title: "Microsoft Learn · Overview of Server Message Block signing", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/overview-server-message-block-signing"}
  - {title: "Microsoft Learn · Advanced security audit policy settings", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/advanced-security-audit-policy-settings"}
  - {title: "CIS Microsoft Windows Server Benchmarks", url: "https://www.cisecurity.org/benchmark/microsoft_windows_server"}
---

## Before you start

- You need: Group Policy rights, a test OU with servers that represent each role, and the Security Compliance Toolkit.
- Good to know: reading and comparing change nothing. Linking baseline GPOs to production OUs changes hundreds of settings at once: do it role by role.

## The process

1. Download the baseline for your version from the Security Compliance Toolkit (it contains GPO backups, a Policy Analyzer rules file and documentation).
2. Import the GPOs (`Baseline-ADImport.ps1` in the package, or `Import-GPO`) and link them to a test OU.
3. Compare with your existing GPOs in **Policy Analyzer** to see conflicts and differences.
4. Test applications for one or two weeks, note the exceptions (an old app that needs NTLM, a scanner that needs SMB1 ...).
5. Create a small exceptions GPO with a higher link order, documented with a reason and an owner.
6. Roll out by role: member servers, then domain controllers (separate baseline), then special servers.

## High-value settings

| Setting | Target value | Why |
|---|---|---|
| SMBv1 | Removed (`Remove-WindowsFeature FS-SMB1`) | Old, exploited, not needed by current systems |
| SMB signing | Required on servers and clients | Blocks NTLM relay over SMB |
| LAN Manager authentication level | Send NTLMv2 response only, refuse LM and NTLM | Old NTLM versions are weak |
| LSA protection (RunAsPPL) | On | Stops most tools from reading LSASS memory |
| Credential Guard | On where supported (not on DCs) | Protects NTLM hashes and Kerberos tickets |
| WDigest | `UseLogonCredential = 0` | No cleartext passwords in memory |
| Local admin | Unique password per server (Windows LAPS) | Stops lateral movement with one shared password |
| Advanced audit policy | Logon, account management, process creation with command line, policy change | Needed to detect and investigate |
| Microsoft Defender | Real-time on, cloud protection, ASR rules in audit then block | Built-in protection |
| PowerShell | Script block logging and module logging on | See what scripts ran |
| Print Spooler | Disabled on servers that do not print, always on DCs | Attack surface (PrintNightmare family) |

## Commands

:::cards
## Check settings
Get-SmbServerConfiguration | Format-List EnableSMB1Protocol, RequireSecuritySignature, EncryptData — SMB server settings
Get-SmbClientConfiguration | Format-List RequireSecuritySignature — SMB client signing
Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\Lsa -Name RunAsPPL, LmCompatibilityLevel -ErrorAction SilentlyContinue — LSA protection and NTLM level
Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard | Select-Object SecurityServicesRunning — Credential Guard running (1 = Credential Guard)
auditpol /get /category:* — effective audit policy
Get-MpComputerStatus | Format-List RealTimeProtectionEnabled, AntivirusSignatureLastUpdated — Defender state
Get-Service Spooler | Select-Object Status, StartType — Print Spooler
## Apply and compare
gpresult /h C:\Temp\gp.html — which GPO set each setting
secedit /export /cfg C:\Temp\local.inf — export local security settings
:::

## Pitfalls

- Requiring SMB signing can lower throughput on old hardware and break very old NAS devices. Test file servers and backup targets.
- Blocking NTLM without first auditing it breaks things silently. Audit NTLM use first (see the script below).
- CIS and Microsoft baselines differ on some settings. Pick one as the reference and document deviations.

## Related scripts and tools

- Script [Get-ClxServerBaseline](../scripts/get-clxserverbaseline.html): reads the key settings of this page on many servers.
- Script [Get-ClxNtlmUsage](../scripts/get-clxntlmusage.html): who still uses NTLM before you restrict it.
- [Windows LAPS](../learn/windows-laps.html), [Active Directory hardening](ad-hardening.html) and [Sysmon](sysmon.html).
