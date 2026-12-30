---
title: "Ransomware: first 24 hours"
summary: "What to do when ransomware hits: contain without destroying evidence, protect backups and identities, find the scope, communicate, report to the authorities, and restore in the right order."
tldr: "Isolate affected machines from the network but do not power them off. Protect the backups and take admin accounts under control first. Find out how far it went before restoring. Call your incident response partner, insurer and the national authority early. Restore from clean, tested backups after the entry point is closed."
verified: 2026-12-22
attack: [T1486, T1490, T1489]
sources:
  - {title: "CISA · #StopRansomware Guide", url: "https://www.cisa.gov/stopransomware/ransomware-guide"}
  - {title: "NCSC Switzerland · Report a cyber incident (voluntary and mandatory)", url: "https://www.report.ncsc.admin.ch/en/"}
  - {title: "NIST SP 800-61 Rev. 3 · Incident Response Recommendations", url: "https://csrc.nist.gov/pubs/sp/800/61/r3/final"}
  - {title: "Microsoft Learn · Ransomware incident response playbook (Defender XDR)", url: "https://learn.microsoft.com/en-us/defender-xdr/playbook-responding-ransomware-m365-defender"}
  - {title: "No More Ransom", url: "https://www.nomoreransom.org/"}
---

## Before you start

- This page is a checklist, not a replacement for an incident response plan written and tested in advance.
- Decide now (not during the incident) who can order to cut the internet link or shut down a site.

![The first 24 hours of a ransomware incident](../img/ransomware-24h.svg)

## Hour 0 to 1: contain

| Do | Do not |
|---|---|
| Disconnect affected machines from the network (pull the cable, disable the switch port, isolate in the EDR) | Power them off: memory holds keys, processes and connections |
| Block outbound internet at the firewall if exfiltration or remote control is suspected | Wipe or reinstall anything yet |
| Disable VPN and remote access entry points until you know the way in | Pay or contact the attackers on your own |
| Note the time of every action, who did it and why | Use mail or chat systems that may be compromised for the crisis team |

## Hour 1 to 4: protect what you need to recover

- **Backups**: disconnect or lock the backup infrastructure; check that immutable and offline copies still exist and are intact.
- **Identities**: reset the passwords of privileged accounts from a clean machine, reset the `krbtgt` password twice (with the replication interval between), revoke cloud sessions and tokens.
- **Evidence**: keep a copy of the ransom note, a sample of encrypted files, firewall, VPN, EDR and Windows logs before they rotate.
- **People**: call the incident response partner, the cyber insurer (they often require it before any action) and management.

## Hour 4 to 24: scope and report

- Which systems are encrypted, which are only accessed, which data left the network? EDR, firewall and proxy logs answer this.
- How did they get in? Phishing, exposed RDP or VPN without MFA, unpatched edge device, stolen credentials.
- Report to the national authority and to the police for a complaint. In Switzerland: the NCSC. Since 1 April 2025 operators of critical infrastructure must report a cyberattack to the NCSC within 24 hours of discovery; other organisations can report voluntarily. Check data protection notification duties if personal data is involved.
- Check No More Ransom for a free decryptor for the strain you have.

## Restore in order

1. Close the entry point and remove the attacker's access (accounts, tools, scheduled tasks, GPOs they created).
2. Rebuild or restore the identity layer first: domain controllers from a clean backup, or a forest recovery.
3. Then the core services: DNS, DHCP, file and mail.
4. Then business applications by priority.
5. Scan every restored system before putting it back on the network.
6. Watch closely for weeks: attackers often come back the same way.

## Pitfalls

- Restoring before knowing the entry point often leads to a second encryption within days.
- Backups taken after the attacker got in may contain their tools. Pick restore points before the first sign of compromise.
- Paying does not guarantee a working decryptor and does not delete stolen data.

## Related scripts and tools

- [Incident first steps](incident-first-steps.html) and [Attack and detect](attack-detect.html).
- [Backup strategy 3-2-1-1-0](../learn/backup-321.html) and [Veeam hardening](veeam-hardening.html).
- Script [Get-ClxKrbtgtStatus](../scripts/get-clxkrbtgtstatus.html): age of the krbtgt password before and after the reset.
