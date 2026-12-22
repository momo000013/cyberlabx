---
title: "SQL Server backup and restore"
summary: "Restore a database correctly: check the backup files, the restore sequence (full, differential, logs), point-in-time restore, tail-log backup and common errors."
tldr: "Restore the last full WITH NORECOVERY, then the last differential, then every log backup in order, and finish WITH RECOVERY. Check files first with RESTORE HEADERONLY and FILELISTONLY. Take a tail-log backup before restoring over a production database."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Restore and recovery overview", url: "https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/restore-and-recovery-overview-sql-server"}
  - {title: "Microsoft Learn · RESTORE statements", url: "https://learn.microsoft.com/en-us/sql/t-sql/statements/restore-statements-transact-sql"}
  - {title: "Microsoft Learn · Tail-log backups", url: "https://learn.microsoft.com/en-us/sql/relational-databases/backup-restore/tail-log-backups-sql-server"}
---

## Before you start

- You need: The backup files, permission to restore databases and enough free disk space.
- Good to know: Reading the backup header only reads; a restore can overwrite a database. Test the restore on another server first.

## 1. Check what is in the backup files

```sql run
RESTORE HEADERONLY FROM DISK = N'E:\Backup\AppDB_full.bak';
RESTORE FILELISTONLY FROM DISK = N'E:\Backup\AppDB_full.bak';
RESTORE VERIFYONLY FROM DISK = N'E:\Backup\AppDB_full.bak' WITH CHECKSUM;
```

`HEADERONLY` shows backup type and date, `FILELISTONLY` the logical file names you need for `MOVE`.

## 2. Tail-log backup

```sql extract
-- Database still online: back up the tail and leave it in RESTORING state
BACKUP LOG [AppDB] TO DISK = N'E:\Backup\AppDB_tail.trn' WITH NORECOVERY;

-- Database damaged or offline (cannot start): NO_TRUNCATE, only in that case
BACKUP LOG [AppDB] TO DISK = N'E:\Backup\AppDB_tail.trn' WITH NO_TRUNCATE;
```

This saves the last transactions before you restore over the database. Microsoft advises using `NO_TRUNCATE` only when the database is damaged or offline.

## 3. Restore sequence

```sql extract
RESTORE DATABASE [AppDB] FROM DISK = N'E:\Backup\AppDB_full.bak' WITH NORECOVERY, REPLACE;
RESTORE DATABASE [AppDB] FROM DISK = N'E:\Backup\AppDB_diff.bak' WITH NORECOVERY;
RESTORE LOG [AppDB] FROM DISK = N'E:\Backup\AppDB_log_1.trn' WITH NORECOVERY;
RESTORE LOG [AppDB] FROM DISK = N'E:\Backup\AppDB_log_2.trn' WITH NORECOVERY;
RESTORE LOG [AppDB] FROM DISK = N'E:\Backup\AppDB_tail.trn' WITH RECOVERY;
```

**Point in time**: on the last log, use `WITH STOPAT = '2026-12-21T10:42:00', RECOVERY`.

**To a new name or path** (test restore): add `MOVE N'AppDB' TO N'F:\Data\AppDB_test.mdf', MOVE N'AppDB_log' TO N'F:\Log\AppDB_test.ldf'`.

## Common errors

| Error | Meaning | Fix |
|---|---|---|
| Database in use | Users connected | `ALTER DATABASE [AppDB] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;` |
| "The tail of the log has not been backed up" | Restoring over a database with log activity | Take a tail-log backup, or `REPLACE` if you accept the loss |
| Log backup "too recent" / LSN gap | A log file is missing or out of order | Restore the logs in sequence, find the missing file |
| Database stuck "Restoring" | Last step used `NORECOVERY` | `RESTORE DATABASE [AppDB] WITH RECOVERY;` |
| Wrong path on the new server | Original drive letters do not exist | Use `MOVE` |

## Pitfalls

- A backup you never restored is a hope, not a backup. Schedule test restores.
- Backups also need `master` and `msdb` (logins, jobs), and the encryption certificate if you use TDE or backup encryption.

Related: [SQL Server basics](../learn/sql-server-basics.html) · [backup status script](../scripts/clx-backup-status.html)
