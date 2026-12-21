---
title: "Zero Trust"
summary: "The principles of Zero Trust according to NIST SP 800-207, its components, and practical first steps for a normal company."
tldr: "Zero Trust means no implicit trust based on network location - every access to every resource is authenticated, authorised and checked again, per session. It is a strategy, not a product. Start with MFA everywhere, device compliance, least privilege and segmentation."
verified: 2026-12-21
sources:
  - {title: "NIST SP 800-207 · Zero Trust Architecture", url: "https://csrc.nist.gov/pubs/sp/800/207/final"}
  - {title: "CISA · Zero Trust Maturity Model", url: "https://www.cisa.gov/zero-trust-maturity-model"}
  - {title: "Microsoft Learn · Zero Trust guidance center", url: "https://learn.microsoft.com/en-us/security/zero-trust/"}
---

## The idea

The old model trusted everything **inside** the network. Once an attacker got in (phishing, VPN flaw), they could move freely. NIST SP 800-207 describes Zero Trust as removing that implicit trust: being on the LAN, or owning the device, is not a reason to grant access.

## Core principles

1. **Verify explicitly**: authenticate and authorise every request using identity, device health, location, and risk.
2. **Least privilege**: give only the access needed, only for as long as needed.
3. **Assume breach**: segment, encrypt, monitor, and limit the blast radius.

## Components (NIST vocabulary)

| Component | Role | Examples |
|---|---|---|
| Policy engine | Decides: allow or deny this request | Conditional access rules |
| Policy administrator | Opens or closes the session | IdP issuing or refusing tokens |
| Policy enforcement point | Sits in front of the resource and enforces | ZTNA gateway, reverse proxy, firewall |
| Signals | Feed the decision | Identity, device compliance (MDM/EDR), threat intel, logs |

## First steps that work

- **MFA everywhere**, phishing-resistant (FIDO2) for admins.
- **Device compliance**: only managed, patched devices reach company data.
- **Conditional access**: block legacy authentication, risky sign-ins, unknown countries.
- **Least privilege**: separate admin accounts, just-in-time admin rights, no daily work as Domain Admin.
- **Segmentation**: users cannot reach server admin ports; servers cannot browse the internet.
- **Replace broad VPN access** with per-application access (ZTNA) where possible.
- **Log and review**: every decision is a log line for the SIEM.

## Pitfalls

- Buying a "Zero Trust product" does not make you Zero Trust. Use the [CISA maturity model](https://www.cisa.gov/zero-trust-maturity-model) to measure progress.
- Legacy apps that only speak NTLM or have no modern authentication need a plan (proxy, isolation, replacement).
