---
title: "SOC and blue team path"
summary: "A step-by-step path through the CyberLabX pages to start in a security operations role."
tldr: "Networks and Windows first, then logs, detection and response. Practise each step in a lab before the next."
verified: 2026-12-26
sources:
  - {title: "MITRE ATT&CK", url: "https://attack.mitre.org/"}
  - {title: "Sigma rules", url: "https://github.com/SigmaHQ/sigma"}
---

## Step 1 · Foundations

- [OSI and TCP/IP models](../learn/osi-tcpip.html), [How DNS works](../learn/dns.html), [TLS and certificates](../learn/tls-certificates.html)
- [Active Directory structure](../learn/active-directory.html), [Kerberos and NTLM](../learn/kerberos-ntlm.html)
- [Linux essentials](../commands/linux-essentials.html), [PowerShell essentials](../commands/powershell-essentials.html)

## Step 2 · Logs

- [What a SOC does](../learn/soc.html) and [How a SIEM works](../learn/siem.html)
- [Log sources and ATT&CK coverage](../harden/log-sources-attack.html)
- [Windows Event IDs that matter](../harden/event-ids.html), [Sysmon](../harden/sysmon.html)

## Step 3 · Detection

- [Sigma rules](../harden/sigma-rules.html), [KQL cheat sheet](../commands/kql.html)
- [Attack then detect](../harden/attack-detect.html)

## Step 4 · Response

- [Incident first steps](../harden/incident-first-steps.html), [First evidence](../harden/dfir-first-evidence.html)
- [Phishing analysis](../harden/phishing-analysis.html), [Ransomware response](../harden/ransomware-response.html)
- [Incident report template](../harden/incident-report-template.html)

## Practise

[Hacking and defence platforms](../training/hacking-platforms.html) and [Labs](../training/labs.html).
