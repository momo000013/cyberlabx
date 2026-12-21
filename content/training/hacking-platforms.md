---
title: "Hands-on platforms: Hack The Box, TryHackMe and more"
summary: "The best platforms to practise offensive and defensive security on legal, ready-made targets: Hack The Box, TryHackMe, Root-Me, PortSwigger, CTFs, blue team labs and vulnerable apps for your own lab."
tldr: "Beginners start on TryHackMe (guided rooms), then move to Hack The Box (realistic machines, Academy for structured paths). Web: PortSwigger Web Security Academy. Blue team: CyberDefenders, Blue Team Labs Online, LetsDefend. Only attack targets the platform gives you."
verified: 2026-12-21
sources:
  - {title: "Hack The Box", url: "https://www.hackthebox.com/"}
  - {title: "TryHackMe", url: "https://tryhackme.com/"}
  - {title: "Root-Me", url: "https://www.root-me.org/"}
  - {title: "PortSwigger Web Security Academy", url: "https://portswigger.net/web-security"}
  - {title: "CTFtime", url: "https://ctftime.org/"}
---

<div class="callout warn"><b>Legal targets only.</b> Attack only the machines and labs a platform gives you, or systems you own. Scanning or attacking anything else is illegal, even "for practice".</div>

## Red team / offensive

| Platform | What you do | Level | Cost |
|---|---|---|---|
| [TryHackMe](https://tryhackme.com/) | Guided "rooms" in the browser, learning paths (Pre Security, Jr Penetration Tester, SOC Level 1…) | Beginner → intermediate | Free tier + subscription |
| [Hack The Box](https://www.hackthebox.com/) | Realistic vulnerable machines, Pro Labs (full networks), seasons | Intermediate → advanced | Free tier + VIP |
| [Hack The Box Academy](https://academy.hackthebox.com/) | Structured modules and job-role paths (pentester, SOC analyst) | Beginner → advanced | Free tier + subscription |
| [Root-Me](https://www.root-me.org/) | Hundreds of challenges (web, network, crypto, forensics), French community, available in English | All levels | Free (Pro for teams) |
| [PortSwigger Web Security Academy](https://portswigger.net/web-security) | Web vulnerabilities with interactive labs, the web reference | All levels | Free |
| [PentesterLab](https://pentesterlab.com/) | Web pentest exercises, code review | Beginner → advanced | Free part + subscription |
| [OverTheWire](https://overthewire.org/wargames/) | Linux and exploitation wargames (start with Bandit) | Beginner → advanced | Free |
| [pwn.college](https://pwn.college/) | Binary exploitation and system security, university course | Intermediate → advanced | Free |
| [Hacker101](https://www.hacker101.com/) | Web hacking videos and CTF (by HackerOne) | Beginner → intermediate | Free |

## Blue team / defensive

| Platform | What you do | Cost |
|---|---|---|
| [CyberDefenders](https://cyberdefenders.org/) | Investigate real-looking incidents: logs, PCAPs, memory, disk | Free tier |
| [Blue Team Labs Online](https://blueteamlabs.online/) | Incident response and forensics challenges | Free tier |
| [LetsDefend](https://letsdefend.io/) | SOC analyst simulator with an alert queue | Free tier |
| [TryHackMe SOC paths](https://tryhackme.com/) | SOC Level 1 / 2, SIEM, threat hunting rooms | Subscription |
| [Hack The Box Sherlocks](https://www.hackthebox.com/) | Defensive investigation scenarios | Free tier + VIP |

## Competitions

| Where | What |
|---|---|
| [CTFtime](https://ctftime.org/) | Calendar of capture-the-flag competitions worldwide, team rankings |
| [picoCTF](https://picoctf.org/) | Beginner-friendly CTF, available all year |

## Vulnerable targets for your own lab

| Target | Use |
|---|---|
| [OWASP Juice Shop](https://owasp.org/www-project-juice-shop/) | Modern vulnerable web shop, covers the OWASP Top 10 |
| [DVWA](https://github.com/digininja/DVWA) | Classic vulnerable PHP web app, adjustable difficulty |
| [VulnHub](https://www.vulnhub.com/) | Downloadable vulnerable VMs |
| [GOAD (Game of Active Directory)](https://github.com/Orange-Cyberdefense/GOAD) | Vulnerable Active Directory lab to build at home |

Run them only on an isolated lab network: see [Hands-on labs](labs.html).

## Suggested path

1. **TryHackMe** Pre Security, then Jr Penetration Tester or SOC Level 1.
2. **PortSwigger** for web, in parallel.
3. **Hack The Box** easy machines, then Academy paths (CPTS for offence, CDSA for defence).
4. **Blue side**: CyberDefenders and Blue Team Labs Online, then rebuild the attacks in your lab with the [purple team loop](../harden/attack-detect.html).
5. Join a **CTF** on CTFtime with a team.
