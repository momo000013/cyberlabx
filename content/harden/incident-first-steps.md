---
title: "Incident response first steps"
summary: "What to do in the first hour of a suspected compromise or ransomware: isolate, preserve evidence, communicate, escalate, and what not to do."
tldr: "Isolate affected machines from the network but do not switch them off, preserve logs and evidence, protect backups and admin accounts, call your incident lead and responders, and report. Do not wipe, do not pay without advice, do not talk to the attacker alone."
verified: 2026-12-21
sources:
  - {title: "NIST SP 800-61 Rev. 3 · Incident Response Recommendations", url: "https://csrc.nist.gov/pubs/sp/800/61/r3/final"}
  - {title: "CISA · #StopRansomware guide", url: "https://www.cisa.gov/stopransomware/ransomware-guide"}
  - {title: "Swiss NCSC · Report a cyber incident", url: "https://www.report.ncsc.admin.ch/"}
  - {title: "No More Ransom", url: "https://www.nomoreransom.org/"}
---

## Before you start

- You need: Administrator access to the affected system and the contact list of your incident team.
- Good to know: Collect evidence before changing anything. Legal duties to report depend on your country and sector.

## The first hour

![incident first hour diagram](../img/incident-first-hour.svg)


| # | Do | Why |
|---|---|---|
| 1 | **Isolate** affected machines: unplug network or isolate via EDR | Stops spread and data theft |
| 2 | **Do not power off** | Memory holds keys, processes and evidence |
| 3 | **Protect backups**: disconnect them, check they are intact | Attackers target backups first |
| 4 | **Secure admin accounts**: reset suspected ones from a clean machine, revoke sessions | Attackers often hold domain admin |
| 5 | **Preserve evidence**: export logs (DCs, firewall, VPN, EDR), take screenshots, note times | Needed for scope, insurance, police |
| 6 | **Start a log** of every action with time and person | Avoids confusion, required later |
| 7 | **Escalate**: incident lead, management, IT provider, cyber insurance hotline | Decisions need authority |
| 8 | **Report**: national CERT (in Switzerland the NCSC), police for crimes, data protection authority if personal data | Legal duties and help |

## Do not

- Wipe and reinstall before the scope is known: the attacker may still be inside.
- Use possibly compromised accounts or machines to investigate.
- Discuss the incident over possibly compromised mail or chat.
- Contact or pay the attacker without legal and expert advice.

## Quick evidence collection (Windows)

```cmd run
wevtutil epl Security C:\IR\%COMPUTERNAME%-Security.evtx
```

Export the Security log to a file. Repeat for `System` and `Microsoft-Windows-PowerShell/Operational`, then copy the files to a clean location.

Tools used by responders: [KAPE](https://www.kroll.com/en/services/cyber-risk/incident-response-litigation-support/kroll-artifact-parser-extractor-kape), [Velociraptor](https://docs.velociraptor.app/), [Hayabusa](https://github.com/Yamato-Security/hayabusa), [Volatility 3](https://github.com/volatilityfoundation/volatility3).

## Prepare before it happens

- A one-page plan: who decides, who to call (with phone numbers on paper), where the backups are.
- Offline or immutable backups, tested restores.
- Central logging with enough retention.
- A tabletop exercise once a year.

Ransomware decryptors may exist for some families: check [No More Ransom](https://www.nomoreransom.org/).

## Check yourself

:::quiz
? A server shows signs of an intrusion. What do you do first?
* Reinstall it at once
+ Isolate it from the network and keep it powered on
* Turn it off
> Turning it off loses what is in memory. Reinstalling destroys the evidence.
? How should the response team talk to each other?
* By the company mail, as usual
+ By a channel outside the affected environment
> An attacker who controls the mail can read your plan.
:::
