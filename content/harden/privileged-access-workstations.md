---
title: "Privileged access workstations"
summary: "Separate administration from daily work: Microsoft's enterprise access model and security levels, what a privileged access workstation must not do, how to build one and how to enforce its use."
tldr: "Administer critical systems only from a dedicated, managed, locked-down device with a separate account: no mail, no general browsing. Then enforce it, so that admin roles cannot be used from anywhere else."
verified: 2026-12-23
attack: [T1078.002, T1550.002]
sources:
  - {title: "Microsoft Learn · Enterprise access model", url: "https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-access-model"}
  - {title: "Microsoft Learn · Privileged access security levels", url: "https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-security-levels"}
  - {title: "Microsoft Learn · Privileged access devices", url: "https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-devices"}
  - {title: "Microsoft Learn · Privileged access interfaces", url: "https://learn.microsoft.com/en-us/security/privileged-access-workstations/privileged-access-interfaces"}
  - {title: "Microsoft Learn · Secure devices and workstations", url: "https://learn.microsoft.com/en-us/security/zero-trust/adopt/implement-privileged-access-devices"}
  - {title: "Microsoft Learn · App Control for Business and AppLocker", url: "https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/appcontrol-and-applocker-overview"}
  - {title: "Microsoft Learn · Credential Guard", url: "https://learn.microsoft.com/en-us/windows/security/identity-protection/credential-guard/configure"}
  - {title: "Microsoft Learn · Conditional Access: filter for devices", url: "https://learn.microsoft.com/en-us/entra/identity/conditional-access/concept-condition-filters-for-devices"}
---

## Before you start

- You need: a list of privileged accounts and of what they administer, hardware with TPM 2.0, and device management (Intune or Group Policy).
- Good to know: a PAW changes how people work. Start with the few accounts that could cause a major incident.

## The model

Microsoft's enterprise access model extends the old AD tiers into a **control plane** (identity and access control), a **management plane** and a **data/workload plane**, plus user and application access. The rule stays the same: a lower plane must never control a higher one.

| Level | For whom | Device |
|---|---|---|
| Enterprise | All users | Managed, security baseline |
| Specialized | Higher business impact: developers of critical systems, executives, sensitive IT admins | Same, no personal enrollment, no local admin rights, application control |
| Privileged | Could cause a major incident: Entra administrator roles, Domain and Enterprise Admins | The PAW: everything above, websites denied by default |

## What a PAW must not do

No email, no office productivity apps, no general web browsing. The same person uses a separate account and device for those. A PAW used as a normal laptop protects nothing.

## Build it

1. Modern hardware: TPM 2.0, Secure Boot, BitLocker, virtualization-based security and memory integrity.
2. Provision from a clean state (Windows Autopilot), with the administrator as a standard user.
3. Apply a security baseline and keep Defender for Endpoint on it.
4. Control applications with **App Control for Business** (preferred over AppLocker), audit first, then enforce.
5. Keep **Credential Guard** on. It needs Windows Enterprise or Education.
6. Firewall: block inbound, allow outbound only what administration and updates need; restrict websites to an allow-list.
7. If a PAW is suspected to be compromised, reinstall it instead of cleaning it.

```powershell run
# Read-only: 1 in the list means Credential Guard is running
(Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard).SecurityServicesRunning
Get-Tpm
Confirm-SecureBootUEFI
```

## Enforce it

A PAW is only a control if administration from other devices fails:

- Conditional Access for administrator roles and Azure management: require MFA and a compliant device, then a second policy that **blocks**, excluding your PAWs with a device filter such as `device.extensionAttribute1 -eq "SAW"`.
- On-premises: restrict where admin accounts can sign in, and accept administration protocols only from PAW or jump server addresses.
- A jump server or virtual desktop helps as an intermediary, but the device used to reach it must still be trusted.

Exclude the emergency access accounts from blocking policies, and try every policy in report-only mode first. Device filters on extension attributes apply only to devices that are managed and compliant, or hybrid joined: unregistered devices have no attributes.

## Pitfalls

- One account for mail and administration cancels the whole design.
- Plan spare devices: an administrator without a PAW will find a workaround.

## Related

- [AD tiering](../learn/ad-tiering.html), [Active Directory hardening](ad-hardening.html), [Zero Trust](../learn/zero-trust.html) and [Windows LAPS](../learn/windows-laps.html).
