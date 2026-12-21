---
title: "Backup and hardware: Veeam, Dell, HPE, Proxmox Backup"
summary: "Official documentation, security bulletins and firmware sources for Veeam Backup & Replication, Dell PowerEdge and iDRAC, HPE ProLiant and iLO, and Proxmox Backup Server."
tldr: "Backup servers are a prime ransomware target: patch Veeam as soon as a security KB is published, keep the backup server out of the production domain (or harden it), and keep at least one immutable or offline copy."
verified: 2026-12-21
sources:
  - {title: "Veeam KB3103 · Security fixes in Veeam Backup & Replication", url: "https://www.veeam.com/kb3103"}
  - {title: "Dell · Security advisories and notices", url: "https://www.dell.com/support/security"}
---

## Veeam

| Link | What it is for |
|---|---|
| [Veeam Help Center](https://helpcenter.veeam.com/) | User guides and PowerShell reference for every Veeam product |
| [Security fixes per release (KB3103)](https://www.veeam.com/kb3103) | Every security fix by Backup & Replication build: what you miss by not upgrading |
| [Veeam knowledge base](https://www.veeam.com/knowledge-base.html) | KB articles, including the "Vulnerabilities resolved in..." bulletins |
| [Veeam best practices](https://bp.veeam.com/) | Design and hardening guides written by Veeam architects |

## Dell

| Link | What it is for |
|---|---|
| [Dell support](https://www.dell.com/support/home/) | Drivers, BIOS, iDRAC and firmware by service tag |
| [Dell security advisories](https://www.dell.com/support/security) | DSA list, subscription to alerts, and a machine-readable API |

## HPE

| Link | What it is for |
|---|---|
| [HPE Support Center](https://support.hpe.com/) | ProLiant firmware, Service Pack for ProLiant, iLO, security bulletins |

## Proxmox Backup Server

| Link | What it is for |
|---|---|
| [Proxmox Backup Server docs](https://pbs.proxmox.com/docs/) | Install, datastores, verify jobs, tape, remote sync |

Script to check restore points: [Get-ClxVeeamRestorePoints](../scripts/get-clxveeamrestorepoints.html).
