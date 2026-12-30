---
title: "Exchange Server hardening"
summary: "Harden on-premises Exchange Server: patching, Extended Protection, AMSI, limiting ECP and remote PowerShell, removing internet exposure, TLS settings, admin tiering, and the Microsoft scripts that check it."
tldr: "On-premises Exchange is a top target. Stay on the latest cumulative and security update, turn on Extended Protection, keep AMSI integration on, publish only OWA, ActiveSync and Autodiscover through a reverse proxy, block ECP and PowerShell from the internet, and run the HealthChecker after every change."
verified: 2026-12-22
attack: [T1190, T1505.003, T1114.002]
sources:
  - {title: "Microsoft Learn · Exchange Server build numbers and release dates", url: "https://learn.microsoft.com/en-us/exchange/new-features/build-numbers-and-release-dates"}
  - {title: "Microsoft Learn · Configure Windows Extended Protection in Exchange Server", url: "https://learn.microsoft.com/en-us/exchange/plan-and-deploy/post-installation-tasks/security-best-practices/exchange-extended-protection"}
  - {title: "Microsoft Learn · Exchange Server AMSI integration", url: "https://learn.microsoft.com/en-us/exchange/antispam-and-antimalware/amsi-integration-with-exchange"}
  - {title: "Microsoft CSS-Exchange · HealthChecker", url: "https://microsoft.github.io/CSS-Exchange/Diagnostics/HealthChecker/"}
  - {title: "Microsoft Learn · Exchange Server TLS configuration best practices", url: "https://learn.microsoft.com/en-us/exchange/exchange-tls-configuration"}
  - {title: "Microsoft Learn · Control remote PowerShell access to Exchange servers", url: "https://learn.microsoft.com/en-us/powershell/exchange/control-remote-powershell-access-to-exchange-servers"}
---

## Before you start

- You need: Organization Management rights and admin rights on the Exchange servers.
- Good to know: Extended Protection, TLS and IIS changes can break clients or hybrid if a prerequisite is missing. Run HealthChecker first and follow its warnings in order.

## Priorities

| # | Action | Why |
|---|---|---|
| 1 | Latest supported version and the latest Security Update | Most attacks used vulnerabilities that already had a patch |
| 2 | Extended Protection on | Blocks NTLM relay to Exchange |
| 3 | AMSI integration with your antivirus | Requests are scanned before Exchange processes them |
| 4 | No ECP, PowerShell or EWS admin access from the internet | The admin surfaces stay internal |
| 5 | TLS 1.2 only, old ciphers off, consistent .NET and SCHANNEL settings | Required for Extended Protection and current clients |
| 6 | Admin accounts in a separate tier, no mailbox, MFA where possible | An admin phished is the whole organisation |
| 7 | Serialized data signing of PowerShell payloads on | Protects against a class of deserialization attacks |
| 8 | Logs kept and forwarded (IIS, HTTPProxy, message tracking, admin audit) | You need them to investigate |

## Commands

:::cards
## Check
Get-ExchangeServer | Format-Table Name, Edition, AdminDisplayVersion — versions (compare with the build number list)
.\HealthChecker.ps1 — full report on one server
.\HealthChecker.ps1 -BuildHtmlServersReport — HTML summary of all servers
Get-AdminAuditLogConfig | Format-List AdminAuditLogEnabled, AdminAuditLogAgeLimit — admin audit settings
## Reduce the surface
Get-User -ResultSize Unlimited | Where-Object RemotePowerShellEnabled | Select-Object Name — who may use remote PowerShell
Set-User -Identity jdoe -RemotePowerShellEnabled $false — remove it for a user
Get-EcpVirtualDirectory | Format-List Server, InternalUrl, ExternalUrl, AdminEnabled — ECP settings
Get-OrganizationConfig | Format-List OAuth2ClientProfileEnabled — modern authentication for Outlook
## Extended Protection
.\ExchangeExtendedProtectionManagement.ps1 -ShowExtendedProtection — current state per virtual directory
.\ExchangeExtendedProtectionManagement.ps1 — enable it after the prerequisites check
:::

## Publishing

- Publish only what users need: OWA, ActiveSync, Autodiscover, MAPI/HTTP, EWS if apps need it.
- Put a reverse proxy or WAF in front, with pre-authentication if possible. Block `/ecp` and `/powershell` from the outside.
- If no user needs OWA from the internet, do not publish it.
- Inbound SMTP from the internet should come through your mail filtering service or gateway only: restrict port 25 to its IPs.

## Pitfalls

- An Exchange server is Tier 0 in practice: it holds strong AD permissions. Admin it from a privileged workstation.
- Mitigation rules (URL rewrite) from the Emergency Mitigation service are a stopgap, not a replacement for the patch.
- Hybrid: Extended Protection needs specific settings on the hybrid server. Read the Microsoft page before turning it on.
- After a compromise, a patch alone is not enough: look for web shells in the IIS folders and new admin accounts.

## Related scripts and tools

- [Exchange patching](exchange-patching.html) and [Exchange certificate problems](../troubleshoot/exchange-certificates.html).
- Script [Test-ClxExchangeHealth](../scripts/test-clxexchangehealth.html): daily health check.
