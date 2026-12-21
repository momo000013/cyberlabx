---
title: "What a SOC does"
summary: "The Security Operations Center: its mission, analyst tiers, tools, processes, metrics, and options for small organisations."
tldr: "A SOC monitors, detects, investigates and responds to security events, usually around a SIEM and EDR. Tier 1 triages alerts, tier 2 investigates and responds, tier 3 hunts and engineers detections. Small organisations often use a managed SOC (MDR) instead of building one."
verified: 2026-12-21
sources:
  - {title: "NIST SP 800-61 Rev. 3 · Incident Response Recommendations", url: "https://csrc.nist.gov/pubs/sp/800/61/r3/final"}
  - {title: "MITRE · 11 Strategies of a World-Class Cybersecurity Operations Center", url: "https://www.mitre.org/news-insights/publication/11-strategies-world-class-cybersecurity-operations-center"}
  - {title: "MITRE ATT&CK", url: "https://attack.mitre.org/"}
---

## Mission

1. **Monitor**: collect logs and telemetry from identity, endpoints, network, cloud.
2. **Detect**: rules, analytics and threat intelligence raise alerts.
3. **Triage**: decide quickly if an alert is real, and how serious.
4. **Investigate**: scope what happened, which accounts and machines.
5. **Respond**: contain (isolate a host, disable an account), eradicate, recover, with IT teams.
6. **Improve**: tune detections, run purple team tests, report.

## Roles

| Tier | Does |
|---|---|
| Tier 1 analyst | Watches the queue, triages alerts, escalates |
| Tier 2 analyst | Deep investigation, incident response |
| Tier 3 / threat hunter | Proactive hunting, malware analysis, new detections |
| Detection engineer | Writes and tests rules (Sigma, KQL, SPL) |
| SOC manager | Processes, staffing, metrics, reporting |

## Tools

SIEM ([how it works](siem.html)), EDR/XDR, SOAR for automation, threat intelligence platform (e.g. [MISP](https://www.misp-project.org/)), ticketing, and a knowledge base of playbooks.

## Metrics that matter

| Metric | Meaning |
|---|---|
| MTTD | Mean time to detect |
| MTTR | Mean time to respond / contain |
| False positive rate | Share of alerts that were not real: drives alert fatigue |
| ATT&CK coverage | Which techniques you can actually detect, tested |

## For smaller organisations

- A **managed SOC / MDR** provider watches your EDR and SIEM 24/7.
- Keep inside: asset inventory, who to call, who may isolate a machine at 3 am, and tested backups.
- Start small: EDR on all endpoints + identity logs + firewall/VPN logs, with clear escalation.

Related: [Incident response first steps](../harden/incident-first-steps.html) · [Attack then detect](../harden/attack-detect.html)
