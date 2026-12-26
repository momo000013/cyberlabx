---
title: "Log sources and ATT&CK coverage"
summary: "Which logs a SOC should collect first, what each one lets you detect, and a simple coverage matrix against MITRE ATT&CK tactics."
tldr: "Collect identity, endpoint, firewall and email logs first. Then score each ATT&CK tactic as covered, partial or blind, and fix the blind ones."
verified: 2026-12-26
sources:
  - {title: "MITRE ATT&CK · Enterprise tactics", url: "https://attack.mitre.org/tactics/enterprise/"}
  - {title: "MITRE ATT&CK · Data sources", url: "https://attack.mitre.org/datasources/"}
  - {title: "NIST SP 800-92 · Log management", url: "https://csrc.nist.gov/pubs/sp/800/92/final"}
---

## Sources to collect

| Priority | Source | What to enable | What it shows |
|---|---|---|---|
| 1 | Domain controllers | Logon, account management, Kerberos auditing | Password spraying, new admins, ticket abuse |
| 1 | Cloud identity | Sign-in and audit logs | Impossible travel, consent to apps, MFA changes |
| 1 | Endpoints | EDR or Sysmon, PowerShell script block logging | Execution, persistence, credential dumping |
| 1 | Firewall and VPN | Allowed and denied connections, VPN logons | Entry points, outbound command and control |
| 2 | Email gateway | Delivery, attachments, forwarding rules | Phishing, data forwarded outside |
| 2 | DNS and proxy | Queries and URLs | Command and control, exfiltration |
| 2 | Hypervisor and backup | Logons, snapshot and job deletion | Preparation of ransomware |
| 3 | Applications and databases | Admin actions, failed logons | Abuse of exposed services |

## Coverage matrix

A starting point: mark what your own sources really give you.

| ATT&CK tactic | Identity | Endpoint | Network | Email |
|---|---|---|---|---|
| Initial access | yes | partial | partial | yes |
| Execution | no | yes | no | no |
| Persistence | yes | yes | no | partial |
| Privilege escalation | yes | yes | no | no |
| Defense evasion | partial | yes | partial | no |
| Credential access | yes | yes | no | no |
| Discovery | partial | yes | partial | no |
| Lateral movement | yes | yes | partial | no |
| Collection | no | partial | no | partial |
| Command and control | no | partial | yes | no |
| Exfiltration | no | partial | yes | partial |
| Impact | partial | yes | no | no |

## How to use it

1. List your sources and how long each is kept.
2. For each tactic, name one rule that would fire, then test it: [Attack then detect](../harden/attack-detect.html).
3. A tactic with no tested rule counts as blind, whatever the tools say.

## Pitfalls

- A source that stops sending is silent: alert on missing logs.
- Default audit policies are often too weak: see [Windows Event IDs that matter](../harden/event-ids.html).
