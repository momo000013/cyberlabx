---
title: "Intune basics"
summary: "Enrolment, configuration, compliance and app protection in Microsoft Intune."
tldr: "Intune manages devices and apps from the cloud. Assign policies to groups before devices enrol, use compliance with Conditional Access, and protect data on personal devices with app protection policies."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Get started with Intune", url: "https://learn.microsoft.com/en-us/intune/fundamentals/get-started"}
  - {title: "Microsoft Learn · Core concepts", url: "https://learn.microsoft.com/en-us/intune/fundamentals/core-concepts"}
  - {title: "Microsoft Learn · Protect data and devices", url: "https://learn.microsoft.com/en-us/intune/device-security/overview"}
---

## The pieces

| Piece | What it does |
|---|---|
| Enrolment | Registers a device (Windows Autopilot, Apple Automated Device Enrollment, Android Enterprise) |
| Configuration profiles | Push settings and restrictions, per platform |
| Compliance policies | Say what a healthy device is; the result is used by Conditional Access |
| App protection policies | Protect company data inside apps, **without** enrolling the device |
| Endpoint security policies | Antivirus, disk encryption, attack surface reduction, account protection (incl. Windows LAPS) |

## Order of a first deployment

1. Set up the tenant, licences and groups.
2. Add the baseline apps and their app protection policies.
3. Create compliance policies and the matching Conditional Access rules.
4. Create configuration profiles.
5. Assign them to groups **before** enrolling, then enrol a pilot group.

## Pitfalls

- A device that is not MDM managed receives no compliance or configuration policy.
- Test Conditional Access with a pilot group and keep an emergency access account outside it.
