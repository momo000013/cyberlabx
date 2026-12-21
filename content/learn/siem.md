---
title: "How a SIEM works"
summary: "Collection, parsing, correlation, alerting and retention - what a SIEM does, what to feed it first, and how it relates to a SOC."
tldr: "A SIEM collects logs from everything, normalises them, correlates events into alerts and keeps them for investigation. Its value depends on what you send it and on the rules you tune. Start with identity, endpoints, firewall/VPN and email."
verified: 2026-12-21
sources:
  - {title: "NIST SP 800-92 · Guide to Computer Security Log Management", url: "https://csrc.nist.gov/pubs/sp/800/92/final"}
  - {title: "Sigma · Generic detection rule format", url: "https://github.com/SigmaHQ/sigma"}
  - {title: "Wazuh documentation", url: "https://documentation.wazuh.com/"}
  - {title: "Microsoft Learn · Microsoft Sentinel overview", url: "https://learn.microsoft.com/en-us/azure/sentinel/overview"}
---

## The pipeline

![siem pipeline diagram](../img/siem-pipeline.svg)


1. **Collect**: agents, syslog, Windows Event Forwarding, cloud APIs send logs to the SIEM.
2. **Parse and normalise**: each source has its own format; the SIEM maps fields (user, source IP, host, action) to a common schema.
3. **Enrich**: add context such as threat intelligence, geolocation, asset owner, user department.
4. **Correlate**: rules combine events ("10 failed logons, then one success, from a new country").
5. **Alert**: a match creates an alert for the SOC, with severity.
6. **Investigate and hunt**: analysts search the stored data.
7. **Retain**: keep logs as long as your regulations and investigations need (often 6-12 months searchable, longer archived).

## What to send first

| Priority | Source | Why |
|---|---|---|
| 1 | Domain controllers / Entra ID sign-ins | Identity is where most attacks show up |
| 1 | EDR / endpoint logs (Sysmon) | Process execution, persistence |
| 1 | Firewall and VPN | Who comes in, what goes out |
| 2 | Email gateway / Exchange | Phishing, forwarding rules |
| 2 | Servers: Exchange, SQL, web | Exploitation of exposed apps |
| 3 | DNS, proxy | Command and control, data exfiltration |

## SIEM, SOAR, XDR, SOC

| Term | What it is |
|---|---|
| SIEM | Collect, correlate, alert, store |
| SOAR | Automates response playbooks (block IP, disable account) |
| EDR / XDR | Endpoint (or extended) detection with response actions |
| SOC | The team and processes that run all of the above, 24/7 or business hours |

## Open-source and common options

[Wazuh](https://wazuh.com/), [Security Onion](https://securityonionsolutions.com/), Elastic Security, Graylog, Microsoft Sentinel, Splunk. Write rules once in [Sigma](https://github.com/SigmaHQ/sigma) and convert them to your SIEM.

## Pitfalls

- **Garbage in, garbage out**: a SIEM without good audit policies on the sources sees nothing. See [Windows Event IDs that matter](../harden/event-ids.html).
- **Alert fatigue**: hundreds of untuned alerts a day means real ones are missed. Tune or remove noisy rules every week.
- **Time sync**: if sources disagree on time (NTP), correlation breaks.
- Test your rules: [Attack then detect](../harden/attack-detect.html).
