---
title: "Azure security basics"
summary: "Subscriptions, roles, network groups and logs: the first security settings in Microsoft Azure."
tldr: "Protect administrators with MFA, give roles at the smallest scope, close management ports and turn on logging."
verified: 2026-12-26
sources:
  - {title: "Microsoft Learn · Azure security fundamentals", url: "https://learn.microsoft.com/en-us/azure/security/fundamentals/"}
  - {title: "Microsoft Learn · Azure RBAC", url: "https://learn.microsoft.com/en-us/azure/role-based-access-control/overview"}
---

## Building blocks

| Item | What it is | Secure it |
|---|---|---|
| Subscription | Billing and rights boundary | Separate production from tests |
| Role assignment | Who may do what, at which scope | Few Owners; use just-in-time where possible |
| Network security group | Traffic filter | No RDP or SSH open to the Internet |
| Key Vault | Secrets and keys | Restrict access, enable logging |
| Activity log | Record of management actions | Send to your SIEM and keep it |

## First checks

```bash run
az account show
az role assignment list --all --output table
az network nsg list --output table
```

## Pitfalls

- Owner at subscription level is rarely needed.
- A storage account can be public by mistake: review public access settings.

Go further: [Azure subscription hardening](../harden/azure-hardening.html) and [audit cloud identities](../harden/cloud-iam-audit.html).
