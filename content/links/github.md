---
title: "GitHub repositories worth knowing"
summary: "Open-source repositories for admins and blue / purple teams: Microsoft support scripts, AD audit tools, Sysmon configs, Sigma rules, event log hunting, SQL Server tooling and Linux / TLS auditing."
tldr: "Start with CSS-Exchange (Exchange health), PingCastle (AD score), sysmon-modular (endpoint telemetry) and Hayabusa or Chainsaw (hunt in event logs). Read a tool's code or README before you run it on production, and download it from the official repository only."
verified: 2026-12-21
sources:
  - {title: "GitHub", url: "https://github.com/"}
---

## Microsoft and Windows

| Repository | What it is for |
|---|---|
| [microsoft/CSS-Exchange](https://github.com/microsoft/CSS-Exchange) | Exchange HealthChecker and other Microsoft support scripts |
| [microsoft/ActiveDirectoryTierModel](https://github.com/microsoft/ActiveDirectoryTierModel/) | Deployment scripts for the AD tier model, see [AD tiering](../learn/ad-tiering.html) |

## Active Directory audit

| Repository | What it is for |
|---|---|
| [netwrix/pingcastle](https://github.com/netwrix/pingcastle) | AD security health check with a score and fixes |
| [SpecterOps/BloodHound](https://github.com/SpecterOps/BloodHound) | Attack paths in AD and Entra ID |
| [ANSSI-FR/ORADAD](https://github.com/ANSSI-FR/ORADAD) | ANSSI's AD data collector for audits |

## Detection and hunting

| Repository | What it is for |
|---|---|
| [olafhartong/sysmon-modular](https://github.com/olafhartong/sysmon-modular) | Modular Sysmon configuration, mapped to ATT&CK |
| [SwiftOnSecurity/sysmon-config](https://github.com/SwiftOnSecurity/sysmon-config) | A simpler, well-commented Sysmon starting configuration |
| [SigmaHQ/sigma](https://github.com/SigmaHQ/sigma) | Generic detection rules that convert to most SIEMs |
| [Yamato-Security/hayabusa](https://github.com/Yamato-Security/hayabusa) | Fast timeline and threat hunting on Windows event logs (Sigma rules) |
| [WithSecureOpenSource/chainsaw](https://github.com/WithSecureOpenSource/chainsaw) | Search and hunt in event logs and the MFT |
| [redcanaryco/atomic-red-team](https://github.com/redcanaryco/atomic-red-team) | Small, safe tests of ATT&CK techniques to check that your detections fire |

## SQL Server, Linux, network

| Repository | What it is for |
|---|---|
| [dataplat/dbatools](https://github.com/dataplat/dbatools) | Hundreds of PowerShell commands for SQL Server admin and migration |
| [Ola Hallengren maintenance solution](https://ola.hallengren.com/) | Standard backup, integrity check and index maintenance jobs |
| [CISOfy/lynis](https://github.com/CISOfy/lynis) | Linux / Unix security audit |
| [jtesta/ssh-audit](https://github.com/jtesta/ssh-audit) | SSH server and client configuration audit |
| [testssl/testssl.sh](https://github.com/testssl/testssl.sh) | TLS protocols and ciphers of any service |
| [darkoperator/Posh-SSH](https://github.com/darkoperator/Posh-SSH) | SSH from PowerShell, used by [Invoke-ClxSshCommands](../scripts/invoke-clxsshcommands.html) |

## This site

| Repository | What it is for |
|---|---|
| [momo000013/cyberlabx](https://github.com/momo000013/cyberlabx) | Every page and script of CyberLabX |
