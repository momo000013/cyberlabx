---
title: "Veeam Backup & Replication hardening"
summary: "Immutability, hardened repository, MFA, encryption and the built-in compliance checks."
tldr: "Keep one copy immutable on a hardened repository, turn on MFA in the console, encrypt what leaves your site, back up the configuration and run the Security & Compliance Analyzer."
verified: 2026-12-22
attack: [T1490, T1485]
sources:
  - {title: "Veeam · Hardened repository", url: "https://helpcenter.veeam.com/docs/vbr/userguide/hardened_repository.html"}
  - {title: "Veeam · Securing backup infrastructure", url: "https://helpcenter.veeam.com/docs/vbr/userguide/securing_backup_infrastructure.html"}
  - {title: "Veeam · Security & Compliance Analyzer", url: "https://helpcenter.veeam.com/docs/vbr/userguide/best_practices_analyzer.html"}
  - {title: "Veeam Best Practice · Encryption", url: "https://bp.veeam.com/vbr/Support/S_Encryption/overview.html"}
---

## Before you start

- You need: Veeam Backup & Replication administrator rights and administrator access to its servers.
- Good to know: Applies changes to the backup infrastructure: check the vendor documentation for your version and keep a configuration backup.

## Checklist

| Area | Do |
|---|---|
| Repository | Hardened Linux repository with immutability (7 to 9999 days) |
| Access | MFA in the console; few administrators; separate accounts |
| Network | Backup components in their own network; restrict outbound connections |
| Encryption | Encrypt every copy that leaves your security domain |
| Configuration | Encrypted configuration backup, stored immutably where possible |
| Control | Run the Security & Compliance Analyzer and fix what fails |

## Remember

- Encryption stops reading, **not deleting**. You need immutability as well.
- Immutability does not replace restore tests: restore a VM and a file regularly.
- A hardened repository uses certificate-based authentication; keep its console access closed.
