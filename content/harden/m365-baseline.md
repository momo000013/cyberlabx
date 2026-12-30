---
title: "Microsoft 365 security baseline"
summary: "A starting baseline for a Microsoft 365 tenant: MFA, emergency accounts, few Global Administrators, no legacy authentication, app consent, mail forwarding, DKIM and DMARC, and the audit log."
tldr: "Require MFA (security defaults or Conditional Access), keep two tested emergency accounts, keep Global Administrators under five, block legacy authentication and external auto-forwarding, set up DKIM and DMARC, and check the audit log is on."
verified: 2026-12-23
attack: [T1078.004, T1528, T1114.003]
sources:
  - {title: "Microsoft Learn · Security defaults", url: "https://learn.microsoft.com/en-us/entra/fundamentals/security-defaults"}
  - {title: "Microsoft Learn · Emergency access accounts", url: "https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/security-emergency-access"}
  - {title: "Microsoft Learn · Mandatory multifactor authentication", url: "https://learn.microsoft.com/en-us/entra/identity/authentication/concept-mandatory-multifactor-authentication"}
  - {title: "Microsoft Learn · Best practices for Entra roles", url: "https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/best-practices"}
  - {title: "Microsoft Learn · Block legacy authentication", url: "https://learn.microsoft.com/en-us/entra/identity/conditional-access/policy-block-legacy-authentication"}
  - {title: "Microsoft Exchange Team · SMTP AUTH Basic authentication disabled by default", url: "https://techcommunity.microsoft.com/blog/exchange/reminder-smtp-auth-basic-authentication-will-be-disabled-by-default-soon/4583078"}
  - {title: "Microsoft Learn · Manage app consent policies", url: "https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/manage-app-consent-policies"}
  - {title: "Microsoft Learn · External email forwarding", url: "https://learn.microsoft.com/en-us/defender-office-365/outbound-spam-policies-external-email-forwarding"}
  - {title: "Microsoft Learn · Preset security policies", url: "https://learn.microsoft.com/en-us/defender-office-365/preset-security-policies"}
  - {title: "Microsoft Learn · Set up DKIM", url: "https://learn.microsoft.com/en-us/defender-office-365/email-authentication-dkim-configure"}
  - {title: "Microsoft Learn · Set up DMARC", url: "https://learn.microsoft.com/en-us/defender-office-365/email-authentication-dmarc-configure"}
  - {title: "Microsoft Learn · Turn auditing on or off", url: "https://learn.microsoft.com/en-us/purview/audit-log-enable-disable"}
  - {title: "Microsoft Learn · Audit log retention policies", url: "https://learn.microsoft.com/en-us/purview/audit-log-retention-policies"}
---

## Before you start

- You need: an administrator account, a test group of users, and the list of devices and applications that send mail or sign in without a person.
- Good to know: Conditional Access needs Microsoft Entra ID P1, Privileged Identity Management needs P2 or ID Governance. Security defaults are free.

<div class="callout warn"><b>Create and test the emergency accounts first.</b> A wrong Conditional Access policy can lock every administrator out.</div>

## 1. Sign-in

- **No P1 licence:** turn on **security defaults** (`Entra ID > Overview > Properties`). Users register MFA, administrators use it at each sign-in, legacy authentication and device code flow are blocked.
- **With P1:** use Conditional Access: MFA for all users, and a policy that blocks legacy authentication (client apps **Exchange ActiveSync clients** and **Other clients**, grant **Block**). Start in report-only mode. If you turn security defaults off, enable your policies right away.
- Microsoft already enforces MFA on its admin portals and on Azure management tools. Service accounts that are user accounts are affected: move them to managed identities or service principals.
- **SMTP AUTH:** Microsoft announced that Basic authentication for SMTP AUTH will be disabled by default, gradually, from about the end of January 2027. Find the printers and applications that use it now.

## 2. Administrators

- Fewer than 5 Global Administrators, fewer than 10 privileged role assignments.
- Cloud-only admin accounts, separate from daily accounts, with just-in-time activation where licensed.
- **Two emergency accounts**: cloud-only on the `onmicrosoft.com` domain, Global Administrator permanently active, phishing-resistant method (passkey or certificate), excluded from the Conditional Access policies that could block them. Alert on every sign-in and test them at least every 90 days. They are still subject to Microsoft's mandatory MFA.

## 3. Applications and mail

- **User consent:** in `Enterprise apps > Consent and permissions`, decide what users may approve: nothing, or only low-risk permissions from verified publishers.
- **External auto-forwarding:** set the outbound spam policy explicitly to **Off** and create exceptions for named cases.
- **Preset security policies** (Standard or Strict) in the Defender portal give a maintained set of anti-spam, anti-malware and anti-phishing settings.
- **DKIM:** publish the two `selector1` and `selector2` CNAME records shown for your domain, then enable signing.
- **DMARC:** start at `p=none`, read the reports, move to `quarantine` then `reject`. Parked domains go straight to `p=reject`.

## 4. Audit log

The unified audit log is on by default except in some small business and trial tenants: check it. Standard retention is 180 days, so export to a SIEM if you need longer.

## Read-only checks

```powershell run
Connect-MgGraph -Scopes "Policy.Read.All","RoleManagement.Read.Directory"
Get-MgPolicyIdentitySecurityDefaultEnforcementPolicy
Get-MgIdentityConditionalAccessPolicy | Select-Object DisplayName, State
```

```powershell run
Connect-ExchangeOnline
Get-AdminAuditLogConfig | Format-List UnifiedAuditLogIngestionEnabled
Get-HostedOutboundSpamFilterPolicy | Select-Object Name, AutoForwardingMode
Get-DkimSigningConfig | Format-List Name, Enabled, Status
```

Microsoft Secure Score in the Defender portal gives a list of next actions: use it to track progress, not as a goal.

## Pitfalls

- A report-only policy protects nothing: give it an end date and switch it on.
- Excluding a whole group "for now" from MFA usually stays forever.
- Preset policies do not include the outbound spam policy: set forwarding yourself.

## Related scripts and tools

- Script [Get-ClxEntraAudit](../scripts/get-clxentraaudit.html): privileged role members, MFA registration, Conditional Access policies.
- Script [Get-ClxMailForwardingAudit](../scripts/get-clxmailforwardingaudit.html) and [Test-ClxMailDnsRecords](../scripts/test-clxmaildnsrecords.html).
- [SPF, DKIM and DMARC](../learn/spf-dkim-dmarc.html) and [Identity and access management](../learn/iam.html).
