---
title: "Detect AI agent attacks (ARTEX) in your logs"
summary: "Hands-on checks for web, sign-in and cloud logs to spot attacks run by AI agents such as ARTEX, and what to do in the first hour."
tldr: "Look for speed and repeated failures, not for a name. One address asking for 100 different pages in a minute, with 50 errors, deserves a look. If you find traces, contain first and investigate next."
verified: 2027-01-01
sources:
  - {title: "Microsoft · What defenders need to know about ARTEX", url: "https://www.microsoft.com/en-us/security/blog/2026/11/25/what-defenders-need-to-know-artex-agentic-ai-framework-threat-actors-abuse/"}
  - {title: "CERT-EU · Beware of ARTEX", url: "https://cert.europa.eu/blog/from-penetration-testing-to-cyber-threat-beware-of-artex"}
  - {title: "Google Threat Intelligence · ARTEX and friends", url: "https://cloud.google.com/blog/topics/threat-intelligence/artex-and-friends-enter-agentic-offensive-frameworks"}
  - {title: "ThreatDefence · Detection and hunting", url: "https://threatdefence.com/article/artex-agentic-attack-framework-detection-hunting"}
  - {title: "NCSC Switzerland · Report an incident", url: "https://www.report.ncsc.admin.ch/en/"}
---

## Before you start

- You need: read access to your web server, sign-in and cloud logs, or written authorisation from their owner.
- Good to know: ARTEX is an open-source penetration testing tool in which AI agents do most of the work. Criminals and state-linked groups abuse it. It brings no new technique, only speed.
- The full story, with the groups, the Swiss cases and the timeline: [ARTEX explained on AI Threat Watch](https://aithreatwatch.net/artex.html).

<div class="callout warn"><b>No link to the tool.</b> This page helps you defend. The original GitHub repository has been taken down, and we do not link to any copy: two of them, on Docker Hub, contained a backdoor.</div>

## What to look for

| Where | Sign | ATT&CK |
|---|---|---|
| Web server | One address, 100 or more different paths and 50 or more errors in one minute (Microsoft's threshold) | T1595 Active Scanning |
| Web server | A request for a page that cannot exist, such as `/zzz-nonexistent-xyz123`, just before a series of guesses | T1595.003 Wordlist Scanning |
| Sign-in | Attempts about one second apart, for 20 to 60 minutes | T1110 Brute Force |
| Server | A web service that starts a shell, `curl` or PowerShell | T1505.003 Web Shell |
| Server | One account reading several kinds of secret file in minutes: `.env`, private keys, cloud credentials | T1552.001 Credentials In Files |
| Cloud | Bursts of trial calls, such as `DryRun` in AWS | T1580 Cloud Infrastructure Discovery |

## 1. Web logs: speed and errors

For nginx or Apache in the usual "combined" format. The command counts, for each address and each minute, the different paths and the errors:

```bash run
awk '{ m=substr($4,2,17); k=$1" "m; if(!((k,$7) in p)){p[k,$7]; n[k]++} if($9 ~ /^4/) e[k]++ }
     END { for(k in n) if(n[k]>=100 && e[k]>=50) print n[k]" paths", e[k]" errors", k }' access.log
```

No line means that no address passed the threshold. It does not mean that nothing happened: a slow agent stays below it. Lower 100 and 50 if your site is small.

Behind a proxy or a CDN, the first field may be the proxy. Log the real client address first.

## 2. Web logs: names that give it away

```bash run
grep -aE 'artex-enrich/|"norma/|artex-auth-pentest|zzz[-_]nonexistent' access.log
```

A match needs checking: other tools can send `norma`, and an authorised test may be running. No match proves nothing, because these names are easy to change.

## 3. Sign-in logs: a steady rhythm

Failed SSH sign-ins by address, on Linux:

```bash run
grep -a 'Failed password' /var/log/auth.log | grep -oE 'from [0-9a-fA-F.:]+' | sort | uniq -c | sort -rn | head
```

On Windows, look for event 4625 (failed sign-in) in series from one address, followed by 4624 (success). See [Event IDs to monitor](event-ids.html).

## 4. Ready-made rules

- Microsoft publishes hunting queries for Defender XDR and Sentinel in the article listed in the sources.
- ThreatDefence publishes [free detection rules on GitHub](https://github.com/ThreatDefence/agentic-attack-detections) for KQL, Sigma, Splunk, Suricata and YARA (MIT licence).
- To write or convert your own, see [Sigma rules](sigma-rules.html) and [KQL](../commands/kql.html).

## If you find traces

1. **Contain at once.** Isolate the machine and revoke its accounts, keys and sessions. Do not wait for a full export of the logs.
2. Keep the logs in a separate place.
3. Look at the minutes after the first contact: new administrators, applications with new credentials, tunnels, scheduled tasks.
4. Replace every secret that the machine could read.
5. Close the way in, not only the address: agents come back by another route.
6. Report it. In Switzerland, use the NCSC form, even if the attack failed. Critical infrastructure has a legal duty to report.

Next steps: [Incident first steps](incident-first-steps.html) and [Collect first evidence](dfir-first-evidence.html).

## Make it harder

- List what is visible from the internet and remove what does not need to be there.
- Install critical updates on exposed systems within 24 hours, as the Swiss NCSC asks.
- Turn on multi-factor sign-in everywhere, starting with administrators.
- Limit the number of requests on sign-in, sign-up and password reset pages.
- Block outgoing traffic that your servers do not need.

## Check yourself

:::quiz
? The search for `artex` in your logs returns nothing. What does it prove?
* You were not attacked
+ Nothing: the name is easy to change
> Behaviour is the more reliable sign. Look at speed, errors and what happened after a sign-in.
? One address asked for 140 different pages in a minute, with 90 errors. What do you do first?
* Block every foreign address
+ Check who it is, then whether one of the requests succeeded
> It can be an authorised scan. What matters most is a success after the failures.
? You confirm that an agent got into a server. What comes first?
+ Isolate the server and revoke its accounts and keys
* Export all the logs, then decide
> These attacks move in minutes. Contain first, and keep the logs that you have.
:::
