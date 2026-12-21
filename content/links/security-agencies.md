---
title: "Security agencies and frameworks"
summary: "Government CERTs and reference frameworks worth following: Swiss NCSC / BACS, ANSSI and CERT-FR, CISA KEV, MITRE ATT&CK, CIS Benchmarks and NIST CSF."
tldr: "For daily patch priorities: CISA KEV (exploited now). For Switzerland: the federal cybersecurity centre's warnings. For Active Directory: ANSSI's AD checklist. For detection coverage: MITRE ATT&CK."
verified: 2026-12-21
sources:
  - {title: "CISA · Known Exploited Vulnerabilities Catalog", url: "https://www.cisa.gov/known-exploited-vulnerabilities-catalog"}
  - {title: "Swiss federal cybersecurity centre", url: "https://www.bacs.admin.ch/en"}
---

## Government and CERTs

| Link | What it is for |
|---|---|
| [Swiss federal cybersecurity centre (BACS / NCSC)](https://www.bacs.admin.ch/en) | Swiss warnings, incident reporting, guidance for companies and municipalities |
| [ANSSI](https://cyber.gouv.fr/) | French national agency: hardening guides (AD, Windows, Linux, logging), in French and English |
| [ANSSI AD checklist](https://cert.cyber.gouv.fr/uploads/ad_checklist.html) | Control points used by ANSSI to audit Active Directory |
| [CERT-FR](https://cert.cyber.gouv.fr/) | French CERT advisories and alerts |
| [CISA KEV catalog](https://www.cisa.gov/known-exploited-vulnerabilities-catalog) | Vulnerabilities exploited in the wild: patch these first. Report script: [Get-ClxKevReport](../scripts/get-clxkevreport.html) |

## Frameworks

| Link | What it is for |
|---|---|
| [MITRE ATT&CK](https://attack.mitre.org/) | Attacker techniques, mapped to detections; see [Attack and detect](../harden/attack-detect.html) |
| [CIS Benchmarks](https://www.cisecurity.org/cis-benchmarks) | Hardening baselines per OS and product |
| [NIST Cybersecurity Framework](https://www.nist.gov/cyberframework) | Govern, Identify, Protect, Detect, Respond, Recover |
