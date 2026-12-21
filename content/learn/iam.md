---
title: "Identity and access management"
summary: "Authentication vs authorisation, the joiner-mover-leaver lifecycle, RBAC, least privilege, MFA, privileged access and access reviews."
tldr: "IAM answers who you are (authentication), what you may do (authorisation) and what you did (accounting). Automate joiners, movers and leavers, grant access through roles, use MFA everywhere, separate admin accounts, and review access regularly."
verified: 2026-12-21
sources:
  - {title: "NIST SP 800-63-4 · Digital Identity Guidelines", url: "https://pages.nist.gov/800-63-4/"}
  - {title: "NIST SP 800-207 · Zero Trust Architecture", url: "https://csrc.nist.gov/pubs/sp/800/207/final"}
  - {title: "Microsoft Learn · Securing privileged access", url: "https://learn.microsoft.com/en-us/security/privileged-access-workstations/overview"}
---

## The three A

| | Question | Examples |
|---|---|---|
| Authentication | Who are you? | Password, MFA, certificate, passkey |
| Authorisation | What may you do? | Groups, roles, ACLs, conditional access |
| Accounting | What did you do? | Logs, audit trails, SIEM |

## Joiner, mover, leaver

| Event | Must happen |
|---|---|
| Joiner | Account created from HR data, standard role access only, MFA enrolled day one |
| Mover | New role access added **and old access removed** (the step most often forgotten) |
| Leaver | Account disabled on the last day, sessions and tokens revoked, mailbox and files handed over, account deleted later |

## Access models

| Model | Idea |
|---|---|
| RBAC | Rights are given to **roles** (groups), users get roles |
| Least privilege | Only the rights needed for the task |
| Just-in-time | Admin rights granted for a limited time on request (PIM) |
| Separation of duties | One person cannot both request and approve, or create and pay |

## Privileged access

- **Separate admin accounts** from daily accounts, never used for mail or browsing.
- Admin work from **dedicated, hardened workstations** or jump hosts.
- **Tiering**: accounts that manage domain controllers never log on to ordinary servers or PCs.
- Local admin passwords unique per machine: [Windows LAPS](https://learn.microsoft.com/en-us/windows-server/identity/laps/laps-overview).
- Service accounts: managed (gMSA) where possible, no interactive logon.

## MFA strength (weakest to strongest)

SMS / voice code → app code (TOTP) → push with number matching → **FIDO2 security key / passkey** (phishing-resistant, use for admins).

## Reviews

- Quarterly review of privileged groups: [privileged members script](../scripts/get-clxprivilegedgroupmembers.html).
- Disable inactive accounts: [inactive users script](../scripts/get-clxinactiveadusers.html).
- Check risky account settings: [account hygiene script](../scripts/get-clxadaccounthygiene.html).
