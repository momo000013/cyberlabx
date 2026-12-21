/*
.SYNOPSIS
    Last full, differential and log backup of every database, with age in hours.

.DESCRIPTION
    Read-only. Reads the backup history in msdb. A database in FULL recovery model
    without recent log backups has a growing transaction log and no point-in-time restore.
    Rows are sorted by the oldest full backup first.

.REQUIREMENTS
    SQL Server 2012 or later. Read access to msdb (db_datareader) and VIEW ANY DATABASE.

.EXAMPLE
    Run in SSMS, or: sqlcmd -S CLX-SQL01 -E -i clx-backup-status.sql

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
*/
SET NOCOUNT ON;

SELECT
    d.name                                            AS database_name,
    d.recovery_model_desc                             AS recovery_model,
    MAX(CASE WHEN b.type = 'D' THEN b.backup_finish_date END) AS last_full,
    MAX(CASE WHEN b.type = 'I' THEN b.backup_finish_date END) AS last_diff,
    MAX(CASE WHEN b.type = 'L' THEN b.backup_finish_date END) AS last_log,
    DATEDIFF(HOUR, MAX(CASE WHEN b.type = 'D' THEN b.backup_finish_date END), GETDATE()) AS full_age_hours,
    DATEDIFF(HOUR, MAX(CASE WHEN b.type = 'L' THEN b.backup_finish_date END), GETDATE()) AS log_age_hours
FROM sys.databases AS d
LEFT JOIN msdb.dbo.backupset AS b
       ON b.database_name = d.name
      AND b.is_copy_only = 0                -- ignore copy-only backups
WHERE d.name <> 'tempdb'                    -- tempdb is never backed up
  AND d.state_desc = 'ONLINE'
GROUP BY d.name, d.recovery_model_desc
ORDER BY last_full ASC;                     -- NULL (never backed up) first
