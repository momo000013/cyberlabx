/*
SYNOPSIS
    Audits SQL Server logins: sysadmin members, SQL logins without password policy or expiration, disabled and orphaned logins, and the state of the sa account.

DESCRIPTION
    Read-only. Reads sys.server_principals, sys.sql_logins, sys.server_role_members and
    sys.database_principals of the current database.
    Findings to review:
    - members of sysadmin (should be a short list of groups, not people one by one)
    - SQL logins with is_policy_checked = 0 or is_expiration_checked = 0
    - the sa login enabled (rename it or disable it; use Windows groups for admins)
    - SQL logins whose password equals the login name, tested with PWDCOMPARE (no password is revealed)
    - database users with no matching login (orphaned users), in the current database:
      run the last query in each user database
    Server-level permissions granted directly (CONTROL SERVER, IMPERSONATE...) are listed too.

    Requirements:
    SQL Server 2012 or later. VIEW ANY DEFINITION, or sysadmin to see every login.

EXAMPLE
    sqlcmd -S CLX-SQL01 -E -i clx-login-audit.sql

NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
*/
SET NOCOUNT ON;

-- 1. sysadmin members
SELECT  m.name AS sysadmin_member, m.type_desc, m.is_disabled, m.create_date
FROM    sys.server_role_members AS rm
JOIN    sys.server_principals   AS r ON r.principal_id = rm.role_principal_id
JOIN    sys.server_principals   AS m ON m.principal_id = rm.member_principal_id
WHERE   r.name = N'sysadmin'
ORDER BY m.name;

-- 2. SQL logins: policy, expiration, weak password (login name used as password), sa
SELECT  l.name,
        l.is_disabled,
        l.is_policy_checked,
        l.is_expiration_checked,
        CASE WHEN PWDCOMPARE(l.name, l.password_hash) = 1 THEN 'password = login name'
             WHEN PWDCOMPARE(N'', l.password_hash) = 1      THEN 'empty password'
             ELSE '' END                                   AS weak_password,
        CASE WHEN l.principal_id = 1 THEN 'this is sa' ELSE '' END AS note,
        LOGINPROPERTY(l.name, 'PasswordLastSetTime')       AS password_last_set,
        LOGINPROPERTY(l.name, 'BadPasswordCount')          AS bad_password_count
FROM    sys.sql_logins AS l
WHERE   l.name NOT LIKE N'##%'
ORDER BY CASE WHEN l.is_policy_checked = 0 THEN 0 ELSE 1 END, l.name;

-- 3. Server permissions granted directly to a login (outside fixed roles)
SELECT  p.name AS grantee, p.type_desc, sp.permission_name, sp.state_desc
FROM    sys.server_permissions AS sp
JOIN    sys.server_principals  AS p ON p.principal_id = sp.grantee_principal_id
WHERE   sp.permission_name IN (N'CONTROL SERVER', N'IMPERSONATE ANY LOGIN', N'ALTER ANY LOGIN', N'IMPERSONATE', N'ALTER ANY CREDENTIAL')
  AND   p.name NOT LIKE N'##%';

-- 4. Orphaned users in the CURRENT database (run in each user database)
SELECT  DB_NAME()  AS database_name,
        dp.name    AS orphaned_user,
        dp.type_desc
FROM    sys.database_principals AS dp
LEFT JOIN sys.server_principals AS sp ON sp.sid = dp.sid
WHERE   dp.type IN ('S', 'U', 'G')
  AND   dp.authentication_type <> 0          -- 0 = no login on purpose (WITHOUT LOGIN users)
  AND   sp.sid IS NULL
  AND   dp.name NOT IN (N'guest', N'INFORMATION_SCHEMA', N'sys', N'dbo');
