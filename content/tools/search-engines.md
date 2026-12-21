---
title: "Security search engines"
summary: "Search engines for internet exposure, threat intelligence, files, URLs, certificates and leaked credentials, and how defenders use them."
tldr: "Attackers search Shodan and Censys for your exposed services - so should you. Use VirusTotal and urlscan for files and links, GreyNoise and AbuseIPDB for IP reputation, crt.sh for certificates, Have I Been Pwned for leaked accounts. Search your own assets and domains only."
verified: 2026-12-21
sources:
  - {title: "Shodan", url: "https://www.shodan.io/"}
  - {title: "Censys Search", url: "https://search.censys.io/"}
  - {title: "VirusTotal", url: "https://www.virustotal.com/"}
  - {title: "Have I Been Pwned", url: "https://haveibeenpwned.com/"}
---

## Exposure: what is visible from the internet

| Engine | Finds | Typical defender query |
|---|---|---|
| [Shodan](https://www.shodan.io/) | Devices and services exposed on the internet, banners, versions | `net:198.51.100.0/24` or `hostname:cyberlabx.lab` |
| [Censys](https://search.censys.io/) | Hosts, services and certificates | Your IP ranges and domain names |
| [crt.sh](https://crt.sh/) | Every certificate issued for a domain (Certificate Transparency) | `%.cyberlabx.lab` to find forgotten subdomains |

## Reputation and threat intelligence

| Engine | Use |
|---|---|
| [VirusTotal](https://www.virustotal.com/) | Scan a file hash, URL, domain or IP with many engines |
| [urlscan.io](https://urlscan.io/) | See what a suspicious link really loads, safely |
| [GreyNoise](https://viz.greynoise.io/) | Is this IP a mass scanner (noise) or targeting you? |
| [AbuseIPDB](https://www.abuseipdb.com/) | Community reports of malicious IPs |
| [AlienVault OTX](https://otx.alienvault.com/) | Threat pulses with indicators |
| [abuse.ch](https://hunting.abuse.ch/) | Malware, botnet and malicious URL feeds (MalwareBazaar, URLhaus, ThreatFox) |

## Leaks and accounts

| Engine | Use |
|---|---|
| [Have I Been Pwned](https://haveibeenpwned.com/) | Was an email address or domain in a known breach? (domain search needs verification) |

## Good practice

- **Upload carefully**: files sent to VirusTotal can be downloaded by its paying users. For internal documents, search by **hash** instead of uploading.
- Look up **only your own assets** or indicators from your own investigations.
- Check exposure regularly: anything listening on the internet should be on your own list first.

More in the [Toolbox](toolbox.html) (category "Analysis & lookup" and "OSINT & exposure").
