---
title: "SQL Server basics"
summary: "Instances, databases and files, recovery models and backup types, ports, authentication, and the T-SQL and sqlcmd commands every admin needs."
tldr: "A SQL Server instance hosts databases made of data files (.mdf/.ndf) and a log file (.ldf). The recovery model decides what backups you need: FULL needs log backups or the log grows forever. Use Windows authentication, back up master/msdb too, and test restores."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Recovery models (SQL Server)", url: "https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/recovery-models-sql-server"}
  - {title: "Microsoft Learn · Backup overview (SQL Server)", url: "https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/backup-overview-sql-server"}
  - {title: "Microsoft Learn · Configure the Windows Firewall to allow SQL Server access", url: "https://learn.microsoft.com/en-us/sql/sql-server/install/configure-the-windows-firewall-to-allow-sql-server-access"}
  - {title: "Microsoft Learn · sqlcmd utility", url: "https://learn.microsoft.com/en-us/sql/tools/sqlcmd/sqlcmd-utility"}
---

## Instances and files

| Item | Notes |
|---|---|
| Default instance | `CLX-SQL01`, TCP 1433 by default |
| Named instance | `CLX-SQL01\APP`, dynamic port, found through SQL Browser (UDP 1434) |
| Data file | `.mdf` (primary), `.ndf` (secondary) |
| Log file | `.ldf`, every change is written here first |
| System databases | `master` (logins, config), `msdb` (jobs, backup history), `model` (template), `tempdb` (recreated at start) |

## Recovery models

| Model | Log backups | Restore to a point in time | Use |
|---|---|---|---|
| SIMPLE | No (log truncates itself) | No, only to the last full/diff | Dev, test, data you can rebuild |
| FULL | Required | Yes | Production |
| BULK_LOGGED | Required | Limited | Temporarily during big imports |

## Backup types

| Type | Contains |
|---|---|
| Full | The whole database |
| Differential | Changes since the last full |
| Log | Log records since the last log backup (FULL / BULK_LOGGED only) |
| Copy-only | A full that does not disturb the backup chain |

## Commands

```sql extract
-- Full backup with checksum, then verify it
BACKUP DATABASE [AppDB] TO DISK = N'E:\Backup\AppDB_full.bak' WITH CHECKSUM, COMPRESSION, STATS = 10;
RESTORE VERIFYONLY FROM DISK = N'E:\Backup\AppDB_full.bak' WITH CHECKSUM;

-- Log backup (FULL recovery model)
BACKUP LOG [AppDB] TO DISK = N'E:\Backup\AppDB_log.trn' WITH CHECKSUM;

-- Integrity check
DBCC CHECKDB ([AppDB]) WITH NO_INFOMSGS;

-- Why does the log not shrink?
SELECT name, recovery_model_desc, log_reuse_wait_desc FROM sys.databases;
```

:::cards
## sqlcmd
sqlcmd -S CLX-SQL01 -E -Q "SELECT @@VERSION" — version, Windows authentication
sqlcmd -S CLX-SQL01\APP -E -i script.sql -o result.txt — run a script file
## PowerShell
Get-Service -Name 'MSSQL*', 'SQLAgent*' — SQL services
Test-NetConnection CLX-SQL01 -Port 1433 — port reachable
:::

## Security essentials

- Prefer **Windows authentication**; if SQL logins are needed, disable or rename `sa` and use strong passwords.
- Never expose SQL Server to the internet.
- Service accounts: dedicated, least privilege, ideally gMSA.
- Encrypt backups or store them where only backup admins can read them: a `.bak` file contains all the data.

Related: [backup status script](../scripts/clx-backup-status.html) · [database sizes script](../scripts/clx-database-sizes.html)
