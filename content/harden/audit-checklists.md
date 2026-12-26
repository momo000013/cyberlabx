---
title: "Security audit checklists"
summary: "Short checklists to review identity, servers, network, backups and Microsoft 365, with the evidence to keep for each point."
tldr: "Answer each line with yes, no or unknown, and keep a proof. Unknown is a finding: it means nobody can show it."
verified: 2026-12-26
sources:
  - {title: "CIS Controls", url: "https://www.cisecurity.org/controls"}
  - {title: "NIST Cybersecurity Framework", url: "https://www.nist.gov/cyberframework"}
  - {title: "ANSSI AD checklist", url: "https://cert.cyber.gouv.fr/uploads/ad_checklist.html"}
---

## Identity

| Check | Evidence to keep |
|---|---|
| MFA on every administrator and remote access account | Policy export, list of exceptions |
| No administrator account used for email or web | Account list with owners |
| Inactive accounts disabled after a set period | Report of accounts and last logon |
| Service accounts have an owner and a rotation date | Inventory |

## Servers and endpoints

| Check | Evidence to keep |
|---|---|
| Every machine is in the inventory | Comparison of inventory and directory |
| Exploited vulnerabilities patched within your deadline | Patch report against the CISA KEV list |
| Unsupported systems listed with a plan | List with end-of-support dates |
| EDR or antivirus reporting from all machines | Console export of silent machines |

## Network

| Check | Evidence to keep |
|---|---|
| No management interface open to the Internet | External scan result |
| Firewall rules reviewed in the last 12 months | Review notes and removed rules |
| Segmentation between users, servers and administration | Diagram and rule extract |

## Backups

| Check | Evidence to keep |
|---|---|
| One copy offline or immutable | Configuration screenshot |
| Restore tested in the last 6 months | Test report with duration |
| Backup administration uses separate accounts | Account list |

## Report

Write each finding with: what was seen, the risk in one sentence, the action, its owner and date. See [Incident report template](../harden/incident-report-template.html) and [Tabletop exercises](../harden/tabletop-exercises.html).
