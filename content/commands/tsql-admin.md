---
title: "Useful T-SQL admin queries"
summary: "Read-only queries for SQL Server admins: version, sessions, blocking, waits, job failures, sysadmin members, index fragmentation and log reuse."
tldr: "A handful of DMV queries answer most daily questions: who is connected, who blocks whom, what the server waits on, which jobs failed, who is sysadmin, and why the log does not shrink. The detailed queries are read-only; the few quick commands that change something are marked."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · System dynamic management views", url: "https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-views/system-dynamic-management-views"}
  - {title: "Microsoft Learn · sys.dm_exec_requests", url: "https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-views/sys-dm-exec-requests-transact-sql"}
  - {title: "Microsoft Learn · sys.dm_os_wait_stats", url: "https://learn.microsoft.com/en-us/sql/relational-databases/system-dynamic-management-views/sys-dm-os-wait-stats-transact-sql"}
  - {title: "Microsoft Learn · sysjobhistory", url: "https://learn.microsoft.com/en-us/sql/relational-databases/system-tables/dbo-sysjobhistory-transact-sql"}
---

## Before you start

- You need: A SQL Server login; most server views need VIEW SERVER STATE or a similar permission.
- Good to know: `SELECT` queries only read; backup, integrity checks and `KILL` act on the server. Some views depend on the SQL Server version.

## Quick commands

:::cards
## Server
SELECT @@VERSION; — version, edition, build
SELECT name, state_desc, recovery_model_desc FROM sys.databases; — databases, state, recovery model
EXEC sp_configure; — server settings
EXEC sp_readerrorlog 0, 1, N'error'; — errors in the current SQL Server log
## Space
EXEC sp_helpdb; — every database with its size
DBCC SQLPERF(LOGSPACE); — log size and % used, per database
EXEC sp_spaceused; — size of the current database
## Sessions
EXEC sp_who2; — sessions, the BlkBy column shows blocking
DBCC INPUTBUFFER(53); — last statement sent by session 53
KILL 53; — ends session 53, rolls back its work
## Integrity and backup
DBCC CHECKDB (N'ClxReports') WITH NO_INFOMSGS; — consistency check of one database
BACKUP DATABASE ClxReports TO DISK = N'D:\Backup\ClxReports.bak' WITH COMPRESSION, CHECKSUM; — full backup (writes a file)
RESTORE VERIFYONLY FROM DISK = N'D:\Backup\ClxReports.bak' WITH CHECKSUM; — checks that a backup file is readable
:::

## Detailed queries

### Version and uptime

```sql run
SELECT @@SERVERNAME AS server_name, @@VERSION AS version, sqlserver_start_time
FROM sys.dm_os_sys_info;
```

### Who is connected

```sql run
SELECT session_id, login_name, host_name, program_name, status, last_request_end_time
FROM sys.dm_exec_sessions
WHERE is_user_process = 1
ORDER BY login_name;
```

### Who blocks whom

```sql run
SELECT r.session_id, r.blocking_session_id, r.wait_type, r.wait_time, r.command,
       DB_NAME(r.database_id) AS database_name, t.text AS sql_text
FROM sys.dm_exec_requests AS r
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) AS t
WHERE r.blocking_session_id <> 0;
```

### What the server waits on (top 10)

```sql run
SELECT TOP (10) wait_type, wait_time_ms / 1000 AS wait_s, waiting_tasks_count
FROM sys.dm_os_wait_stats
WHERE wait_type NOT LIKE 'SLEEP%' AND wait_type NOT LIKE '%QUEUE%' AND wait_type NOT LIKE 'XE%'
ORDER BY wait_time_ms DESC;
```

Waits accumulate since the last restart. The exclusion list here is short; idle waits can still appear.

### Failed SQL Agent jobs (last 7 days)

```sql run
SELECT j.name AS job_name, h.step_name, h.run_date, h.run_time, h.message
FROM msdb.dbo.sysjobhistory AS h
JOIN msdb.dbo.sysjobs AS j ON j.job_id = h.job_id
WHERE h.run_status = 0                                       -- 0 = failed
  AND h.run_date >= CONVERT(int, CONVERT(char(8), DATEADD(DAY, -7, GETDATE()), 112))
ORDER BY h.run_date DESC, h.run_time DESC;
```

### Who is sysadmin

```sql run
SELECT m.name AS member, m.type_desc
FROM sys.server_role_members AS rm
JOIN sys.server_principals AS r ON r.principal_id = rm.role_principal_id
JOIN sys.server_principals AS m ON m.principal_id = rm.member_principal_id
WHERE r.name = 'sysadmin';
```

### Why the log does not shrink

```sql run
SELECT name, recovery_model_desc, log_reuse_wait_desc FROM sys.databases;
```

`LOG_BACKUP` = no log backups in FULL recovery. `ACTIVE_TRANSACTION` = a long open transaction.

### Index fragmentation (current database)

```sql run
SELECT OBJECT_NAME(s.object_id) AS table_name, i.name AS index_name,
       s.avg_fragmentation_in_percent, s.page_count
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') AS s
JOIN sys.indexes AS i ON i.object_id = s.object_id AND i.index_id = s.index_id
WHERE s.page_count > 1000 AND s.avg_fragmentation_in_percent > 30
ORDER BY s.avg_fragmentation_in_percent DESC;
```

Related scripts: [backup status](../scripts/clx-backup-status.html) · [database sizes](../scripts/clx-database-sizes.html)
