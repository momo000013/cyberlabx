/*
.SYNOPSIS
    Size of every database file, used space and free space, in MB.

.DESCRIPTION
    Read-only. Uses sys.master_files for the allocated size. Used space is read per
    database with FILEPROPERTY, so the query loops over online databases.

.REQUIREMENTS
    SQL Server 2012 or later. VIEW ANY DEFINITION, and access to each database.

.EXAMPLE
    sqlcmd -S CLX-SQL01 -E -i clx-database-sizes.sql

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
*/
SET NOCOUNT ON;

CREATE TABLE #files (
    database_name sysname, file_name sysname, type_desc nvarchar(60),
    size_mb decimal(18,1), used_mb decimal(18,1), physical_name nvarchar(260)
);

DECLARE @db sysname, @sql nvarchar(max);
DECLARE dbs CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM sys.databases WHERE state_desc = 'ONLINE';
OPEN dbs;
FETCH NEXT FROM dbs INTO @db;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'USE ' + QUOTENAME(@db) + N';
    INSERT #files
    SELECT DB_NAME(), name, type_desc,
           size / 128.0,                                    -- pages of 8 KB -> MB
           FILEPROPERTY(name, ''SpaceUsed'') / 128.0,
           physical_name
    FROM sys.database_files;';
    EXEC sys.sp_executesql @sql;
    FETCH NEXT FROM dbs INTO @db;
END
CLOSE dbs; DEALLOCATE dbs;

SELECT database_name, file_name, type_desc, size_mb, used_mb,
       size_mb - used_mb AS free_mb, physical_name
FROM #files
ORDER BY size_mb DESC;

DROP TABLE #files;
