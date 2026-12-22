---
title: "Backup strategy: 3-2-1-1-0 and immutability"
summary: "How to design backups that survive ransomware: the 3-2-1-1-0 rule, immutable and air-gapped copies, RPO and RTO, retention, testing restores, and how to protect the backup server itself."
tldr: "Keep 3 copies of the data, on 2 different media, 1 off-site, 1 offline or immutable, with 0 errors in restore tests. Ransomware attackers go after backups first: isolate the backup server from the domain, use immutable storage, and test restores on a schedule."
verified: 2026-12-22
sources:
  - {title: "CISA · #StopRansomware Guide", url: "https://www.cisa.gov/stopransomware/ransomware-guide"}
  - {title: "NCSC (UK) · Offline backups in an online world", url: "https://www.ncsc.gov.uk/blog-post/offline-backups-in-an-online-world"}
  - {title: "NIST SP 800-34 Rev. 1 · Contingency Planning Guide", url: "https://csrc.nist.gov/pubs/sp/800/34/r1/upd1/final"}
  - {title: "Veeam Help Center · Hardened Repository", url: "https://helpcenter.veeam.com/docs/backup/vsphere/hardened_repository.html"}
  - {title: "Microsoft Learn · Backup and restore plan to protect against ransomware", url: "https://learn.microsoft.com/en-us/azure/security/fundamentals/backup-plan-to-protect-against-ransomware"}
---

![3-2-1-1-0 backup rule](../img/backup-32110.svg)

## The rule

| Number | Meaning | Example |
|---|---|---|
| 3 | Three copies of the data: production plus two backups | VM in production, backup on disk, copy on tape or in the cloud |
| 2 | On two different media or storage types | Disk repository and object storage |
| 1 | One copy off-site | Second site, cloud |
| 1 | One copy offline, air-gapped or immutable | Tape out of the library, S3 Object Lock, hardened Linux repository |
| 0 | Zero errors: restores are tested and work | Automated restore tests (SureBackup or similar) |

## Words to agree on

| Term | Question it answers |
|---|---|
| RPO (recovery point objective) | How much data can we lose? Sets the backup frequency |
| RTO (recovery time objective) | How long can we be down? Sets the restore method and bandwidth |
| Retention | How far back can we go? Often days for operational restores, months or years for archives |
| Immutability | For how many days can nobody, not even an admin, delete or change a backup? |

## Design for ransomware

- **Separate the backup infrastructure from the production domain.** Backup servers in a workgroup or a dedicated management domain, with their own admin accounts and MFA.
- **Immutable copies**: object storage with Object Lock in compliance mode, or a hardened Linux repository with immutability. Choose an immutability period longer than the time an attacker may stay unnoticed.
- **Offline copy**: tapes ejected from the library, or a copy job to a storage that is disconnected most of the time.
- **Protect credentials**: no domain admin account on the backup console, no saved credentials in scripts.
- **Monitor deletions**: alerts when backups or restore points are deleted or retention is lowered.

## Test restores

- Restore a full VM, a single file, a database and an AD object at least once a quarter, and after every major change.
- Measure the time: it is your real RTO.
- Keep a written restore procedure that works without the production AD (where are the passwords, the license, the encryption keys?).

## Pitfalls

- Snapshots are not backups: they live on the same storage and disappear with it.
- Replication (DFS-R, storage replication) copies deletions and encryption too.
- Backup encryption keys and the backup server configuration must be stored outside the backup itself.
- A backup that was never restored is only a hope.

## Related scripts and tools

- Script [Get-ClxVeeamRestorePoints](../scripts/get-clxveeamrestorepoints.html): last restore point per VM and its age.
- [Veeam hardening](../harden/veeam-hardening.html) and [Ransomware: first 24 hours](../harden/ransomware-response.html).
- [VM snapshots and backups](../troubleshoot/vm-snapshots-backups.html).
