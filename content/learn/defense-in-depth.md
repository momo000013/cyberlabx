---
title: "Defense in depth"
summary: "Layered security: the layers from policies to data, what controls belong on each, and how to check you have no single point of failure."
tldr: "Assume any single control will fail and stack independent layers: policies and people, physical, perimeter, network, endpoint, application, data, with identity and monitoring across all of them. An attacker must beat every layer; you only need one to stop or detect them."
verified: 2026-12-21
sources:
  - {title: "NIST Cybersecurity Framework 2.0", url: "https://www.nist.gov/cyberframework"}
  - {title: "CIS Critical Security Controls", url: "https://www.cisecurity.org/controls"}
  - {title: "NIST SP 800-53 Rev. 5 · Security and Privacy Controls", url: "https://csrc.nist.gov/pubs/sp/800/53/r5/upd1/final"}
---

## The layers

| Layer | Example controls |
|---|---|
| Policies, procedures, awareness | Security policy, phishing training, incident plan, supplier rules |
| Physical | Locked server rooms, badge access, cameras, device disposal |
| Perimeter | Firewall, VPN with MFA, email and web filtering, DDoS protection |
| Internal network | VLAN segmentation, inter-VLAN firewall rules, NAC, IDS |
| Endpoint | Patching, EDR, application control, disk encryption, local firewall |
| Application | Secure configuration, WAF, code review, dependency scanning |
| Data | Classification, encryption, backups (offline / immutable), DLP |
| Identity (across all) | MFA, least privilege, separate admin accounts, conditional access |
| Monitoring (across all) | Central logs, SIEM, alerting, tested response |

## Prevent, detect, respond

Each layer should ideally do at least one of:

- **Prevent**: block the action (firewall rule, MFA, patch).
- **Detect**: notice it (log + alert).
- **Respond / recover**: limit the damage (isolation, backups).

A control that only prevents, with no logging, fails silently the day it is bypassed.

## Quick self-check

- If a user's password is stolen, what still stops the attacker? (MFA, conditional access)
- If a PC is infected, can it reach the servers' admin ports? (segmentation)
- If an admin account is compromised, can it delete the backups? (offline / immutable backups)
- Would you notice an attacker within a day? (monitoring, [SIEM](siem.html))

Frameworks to structure the work: [CIS Controls](https://www.cisecurity.org/controls) (prioritised list), [NIST CSF 2.0](https://www.nist.gov/cyberframework) (programme level).
