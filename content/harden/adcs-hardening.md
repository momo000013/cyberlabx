---
title: "AD CS hardening (ESC1 to ESC8)"
summary: "How to harden Active Directory Certificate Services: the eight classic escalation paths (ESC1 to ESC8), the settings that close them, and the events to watch."
tldr: "A CA that issues certificates for logon is as powerful as a domain controller. Treat it as Tier 0, remove Supply in the request from templates that allow logon, turn off the EDITF_ATTRIBUTESUBJECTALTNAME2 flag, keep Manage CA rights with admins only, and put HTTPS plus Extended Protection on every web enrollment endpoint. Then turn on CA auditing and watch template and permission changes."
verified: 2026-12-22
attack: [T1649]
sources:
  - {title: "SpecterOps · Certified Pre-Owned (ESC1 to ESC8 and the defensive guidance)", url: "https://specterops.io/wp-content/uploads/sites/3/2022/06/Certified_Pre-Owned.pdf"}
  - {title: "Microsoft Defender for Identity · Certificate security posture assessments", url: "https://learn.microsoft.com/en-us/defender-for-identity/security-posture-assessments/certificates"}
  - {title: "Microsoft Support · KB5005413 Mitigating NTLM relay attacks on AD CS", url: "https://support.microsoft.com/en-us/servicing/os/windows-server/2021/07/kb5005413-mitigating-ntlm-relay-attacks-on-active-directory-certificate-services-ad-cs"}
  - {title: "Microsoft Support · KB5014754 Certificate-based authentication changes on domain controllers", url: "https://support.microsoft.com/en-us/servicing/os/windows-server/2022/05/kb5014754-certificate-based-authentication-changes-on-windows-domain-controllers"}
  - {title: "Microsoft Learn · Securing PKI: Appendix A, events to monitor", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-R2-and-2012/dn786423(v=ws.11)"}
  - {title: "Microsoft Learn · certutil", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/certutil"}
---

## Before you start

- You need: Read access to the CA and to Active Directory. Local administrator on the CA to change its settings.
- Good to know: Checks only read. Every change below can stop certificate enrollment for some users or devices, so test it in a lab first and keep a backup of the CA.

<div class="callout warn"><b>Test before you change.</b> Removing a flag or a right on a production CA can break VPN, Wi-Fi, smart card or web server certificates. Change one thing at a time and check enrollment afterwards.</div>

## Why a CA is Tier 0

An enterprise CA issues certificates that Windows accepts for logon. If an attacker can get a certificate that names a privileged account, they can log on as that account. That is why the CA servers, their templates and their permissions belong in the same protection tier as domain controllers (see [AD tiering](../learn/ad-tiering.html)). The SpecterOps paper "Certified Pre-Owned" names eight such paths, numbered ESC1 to ESC8. The numbering is now used by most tools and reports.

## The eight paths and the fix

| ID | What is wrong | The fix |
|---|---|---|
| ESC1 | A template with a logon EKU (such as Client Authentication) lets the requester supply the subject (Supply in the request), without manager approval | Turn off Supply in the request, or remove the logon EKUs. Restrict who can enroll. Turn on CA certificate manager approval if the template must stay |
| ESC2 | A template with the Any Purpose EKU, or no EKU, that unprivileged users can enroll in | Use only the EKUs the template needs. Limit enrollment to privileged groups |
| ESC3 | A template with the Certificate Request Agent EKU, and no enrollment agent restrictions | Limit enrollment agents in the CA properties (Enrollment Agents tab). Limit who can enroll in the agent template |
| ESC4 | Weak permissions on a template: an unprivileged group can write to it | Remove Full control, Write DACL, Write owner and Write property from unprivileged groups. Make a privileged, monitored account the owner |
| ESC5 | Weak permissions on other PKI objects in Active Directory (containers, the CA object) | Review who can write to the PKI objects. Only PKI and domain admins should |
| ESC6 | The CA flag EDITF_ATTRIBUTESUBJECTALTNAME2 is on, so requesters can add a subject alternative name to any template | Turn the flag off (command below) |
| ESC7 | Unprivileged groups hold Manage CA or Manage Certificates on the CA | Remove those rights from everyone but the PKI administrators |
| ESC8 | Web enrollment endpoints accept NTLM without HTTPS or Extended Protection, so a relayed authentication can request a certificate | Disable HTTP, require HTTPS, enable Extended Protection (EPA), reduce NTLM |

Microsoft Defender for Identity also reports two newer items: ESC11 (RPC enrollment without encryption) and ESC15 (a template flaw fixed by a security update, CVE-2024-49019). For ESC11 see below. For ESC15, Microsoft's remediation is to remove enrollment rights for unprivileged users on the affected templates, turn off Supply in the request, and install the relevant security update on the AD CS servers.

## Audit the current state

:::cards
## Templates
certutil -CATemplates — templates published on this CA
certtmpl.msc — template console: Security tab for rights, Subject Name tab for Supply in the request
## The CA
certutil -getreg policy\EditFlags — current CA edit flags
certsrv.msc — CA properties, Security tab: who has Manage CA and Issue and Manage Certificates
certsrv.msc — CA properties, Enrollment Agents tab: enrollment agent restrictions
## Web enrollment
inetmgr — IIS Manager: bindings, Authentication and SSL Settings of the enrollment sites
:::

Look for templates that combine three things: a logon EKU, the Supply in the request setting, and enrollment rights for broad groups such as Domain Users or Authenticated Users. Those are the ESC1 candidates.

## Fix ESC6: the CA flag

```text run
certutil -getreg policy\EditFlags
```

If the output lists `EDITF_ATTRIBUTESUBJECTALTNAME2`, turn it off. This is the command Microsoft gives in its Defender for Identity assessment:

```text run
certutil -setreg policy\EditFlags -EDITF_ATTRIBUTESUBJECTALTNAME2
net stop certsvc & net start certsvc
```

The CA service stops for a moment during the restart. Run it outside business hours.

## Fix ESC8: web enrollment

Microsoft's guidance in KB5005413 is: enable Extended Protection for Authentication (EPA) and disable HTTP. It names two services:

- Certificate Authority Web Enrollment
- Certificate Enrollment Web Service

The steps:

1. In IIS Manager, set EPA to **Required** for each of the two services.
2. For Certificate Enrollment Web Service, the page also asks you to edit the `web.config` file of the service and add an extended protection policy. `Always` matches the Required setting in the console.
3. Turn on **Require SSL** so that only HTTPS connections are possible.
4. Restart IIS from an elevated prompt.

```xml extract
<transport clientCredentialType="Windows">
  <extendedProtectionPolicy policyEnforcement="Always" />
</transport>
```

```text run
iisreset /restart
```

Where you can, also reduce NTLM: in IIS, set Windows authentication to **Negotiate:Kerberos** on the CA web servers, and use the group policy "Network security: Restrict NTLM: Incoming NTLM traffic" on the AD CS servers. See [Kerberos and NTLM](../learn/kerberos-ntlm.html). If you do not need web enrollment at all, remove the role service: this closes ESC8 for good.

Note: KB5005413 lists Windows Server 2008 to 2019 in its "Applies to" section. Check the current Microsoft page for newer systems.

## Fix ESC11: encrypt RPC enrollment

Microsoft's assessment checks the flag `IF_ENFORCEENCRYPTICERTREQUEST`. It is on by default, but it is sometimes turned off for old clients. Turn it back on once no old client needs it:

```text run
certutil -setreg CA\InterfaceFlags +IF_ENFORCEENCRYPTICERTREQUEST
net stop certsvc & net start certsvc
```

## Keep certificate logon strict (KB5014754)

Since the update of May 10, 2022, enterprise CAs add a non-critical SID extension (OID 1.3.6.1.4.1.311.25.2) to certificates issued from online templates. Domain controllers use it for strong mapping. The setting is the registry value `StrongCertificateBindingEnforcement` (REG_DWORD) under this key:

```text extract
HKLM\SYSTEM\CurrentControlSet\Services\Kdc
```

| Value | Mode |
|---|---|
| 0 | Mapping check disabled. Microsoft says: not recommended |
| 1 | Compatibility: a certificate without a strong mapping is accepted only if the account is older than the certificate |
| 2 | Full Enforcement: a certificate without a strong mapping is refused |

According to Microsoft, domain controllers move to Full Enforcement with the update of 11 February 2025, and the registry key is no longer supported after the update of 9 September 2025. The KDC logs events 39, 40 and 41 (System log, source Kdcsvc) for certificates that fail the checks. Do not remove the SID extension from a template (flag `0x00080000` in `msPKI-Enrollment-Flag`) unless you have no other strong mapping: Microsoft warns that this removes the protection.

## Turn on auditing and watch

CA events are only written when auditing is on for the CA. Watch these events in the Security log:

| ID | Meaning | Why it matters |
|---|---|---|
| 4882 | Security permissions for Certificate Services changed | Someone changed who can manage or enroll |
| 4885 | Audit filter for Certificate Services changed | Monitoring may have been turned off |
| 4886 / 4887 | Certificate request received / certificate issued | Watch issuance for privileged accounts |
| 4890 | Certificate manager settings changed | Approval rules changed |
| 4892 | A property of Certificate Services changed | Includes CA setting changes |
| 4898 / 4899 / 4900 | Template loaded / updated / security updated | A template was added or modified |

Send these events to your SIEM (see [event IDs](event-ids.html) and [attack detection](attack-detect.html)). An alert on 4899 and 4900 for templates you did not change is a strong signal.

## Pitfalls

- Fixing templates is not enough: the CA flag (ESC6), the CA rights (ESC7) and the web endpoints (ESC8) are separate.
- Unpublishing a template from the CA stops enrollment at once. Check who uses it first.
- Do not run the CA on a general-purpose server. Keep it patched, with few administrators, and back it up (including the private key) offline.
- A tool or report that says "no ESC finding" has checked only the cases it knows. Review templates and rights by hand once a year.

## Related

- [Active Directory hardening](ad-hardening.html)
- [Kerberos and NTLM](../learn/kerberos-ntlm.html)
- [TLS and certificates](../learn/tls-certificates.html)
- [Audit AD CS certificate templates (script)](../scripts/get-clxadcstemplateaudit.html)
- [Privileged group members (script)](../scripts/get-clxprivilegedgroupmembers.html)
