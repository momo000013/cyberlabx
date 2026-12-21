---
title: "Microsoft: AD, tiering, Exchange, Windows"
summary: "Official Microsoft links an admin opens every week: Active Directory security and the tier model, Exchange Server builds and HealthChecker, Windows security baselines, patches, lifecycle and Sysinternals."
tldr: "Bookmark three: the Security Update Guide (what to patch), Exchange build numbers (are you current?) and the AD tier model guide (how to protect admins). Everything else on this page is reference for when you need it."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn", url: "https://learn.microsoft.com/"}
---

## Active Directory and tiering

| Link | What it is for |
|---|---|
| [Tier model for AD DS](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/tier-model) | Microsoft's current guide: Tier 0 / 1 / 2, PAWs, rules and rollout steps |
| [AD Tier Model deployment guide](https://microsoft.github.io/ActiveDirectoryTierModel/) | Step-by-step deployment, with scripts on [GitHub](https://github.com/microsoft/ActiveDirectoryTierModel/) |
| [Enterprise access model](https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-access-model) | How tiers extend to cloud and hybrid (control, management, data planes) |
| [Privileged access devices (PAW)](https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-devices) | Why admins need dedicated, hardened workstations |
| [Best practices for securing AD](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/best-practices-for-securing-active-directory) | The classic reference: attack surface, privileged accounts, monitoring |
| [Windows LAPS](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview) | A different local admin password on every machine |
| [Protected Users group](https://learn.microsoft.com/en-us/windows-server/security/credentials-protection-and-management/protected-users-security-group) | Extra credential protection for admin accounts |
| [Reset the krbtgt password](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/forest-recovery-guide/ad-forest-recovery-reset-the-krbtgt-password) | Procedure and the double-reset rule |

## Exchange Server

| Link | What it is for |
|---|---|
| [Exchange Server documentation](https://learn.microsoft.com/en-us/exchange/exchange-server) | Install, upgrade, architecture, cmdlets |
| [Build numbers and release dates](https://learn.microsoft.com/en-us/exchange/new-features/build-numbers-and-release-dates) | Compare with the AdminDisplayVersion that `Get-ExchangeServer` returns, to know if you are current |
| [CSS-Exchange](https://microsoft.github.io/CSS-Exchange/) | Microsoft support scripts: HealthChecker, SetupAssist, mail-flow and security checks |
| [Exchange Online documentation](https://learn.microsoft.com/en-us/exchange/exchange-online) | Cloud and hybrid |

## Windows and patching

| Link | What it is for |
|---|---|
| [Security Update Guide (MSRC)](https://msrc.microsoft.com/update-guide) | Every CVE Microsoft fixes, by month, with KB and severity |
| [Windows release health](https://learn.microsoft.com/en-us/windows/release-health/) | Known issues of the monthly updates, before you deploy them |
| [Security Compliance Toolkit](https://www.microsoft.com/en-us/download/details.aspx?id=55319) | Microsoft security baselines as GPO backups, plus Policy Analyzer |
| [Product lifecycle](https://learn.microsoft.com/en-us/lifecycle/) | End-of-support dates for every Microsoft product |
| [Sysinternals](https://learn.microsoft.com/en-us/sysinternals/) | Process Explorer, Autoruns, Sysmon, PsExec and the rest. Download them from here, never from a mirror |
| [Windows Server documentation](https://learn.microsoft.com/en-us/windows-server/) | Roles, features, commands reference |
| [Hyper-V](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/hyper-v-overview) | Microsoft's hypervisor |
| [Remote Desktop Services](https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/remote-desktop-services-overview) | RDS farms, gateway, licensing |

## Identity and cloud

| Link | What it is for |
|---|---|
| [Microsoft Entra documentation](https://learn.microsoft.com/en-us/entra/) | Entra ID (ex Azure AD), Conditional Access, Entra Connect |
| [Azure Virtual Desktop](https://learn.microsoft.com/en-us/azure/virtual-desktop/) | Microsoft's cloud VDI |
