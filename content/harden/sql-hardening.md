---
title: "SQL Server hardening"
summary: "Secure SQL Server: authentication, sa account, least privilege, service accounts, network exposure, encryption, features to disable, patching and auditing."
tldr: "Use Windows authentication, disable or rename sa, give applications only the rights they need (no sysadmin), run services under low-privilege or managed accounts, never expose SQL to the internet, encrypt connections and backups, keep xp_cmdshell off, patch, and audit logins."
verified: 2026-12-21
attack: [T1190, T1505.001, T1110]
sources:
  - {title: "Microsoft Learn · Security best practices for SQL Server", url: "https://learn.microsoft.com/en-us/sql/relational-databases/security/sql-server-security-best-practices"}
  - {title: "Microsoft Learn · xp_cmdshell server configuration option", url: "https://learn.microsoft.com/en-us/sql/database-engine/configure-windows/xp-cmdshell-server-configuration-option"}
  - {title: "Microsoft Learn · SQL Server Audit", url: "https://learn.microsoft.com/en-us/sql/relational-databases/security/auditing/sql-server-audit-database-engine"}
  - {title: "CIS Benchmarks (Microsoft SQL Server)", url: "https://www.cisecurity.org/cis-benchmarks"}
---

## Before you start

- You need: sysadmin, or the specific permissions for each setting, and a tested backup.
- Good to know: The check queries only read; checklist items change the server and can affect applications.

## Checklist

| # | Measure |
|---|---|
| 1 | **Windows authentication** where possible; if mixed mode is needed, strong password policy on SQL logins |
| 2 | **Disable `sa`** (or rename it) |
| 3 | Applications get **db_datareader / db_datawriter or custom roles**, never sysadmin or db_owner by default |
| 4 | SQL services under **dedicated low-privilege accounts or gMSA**, not LocalSystem or a domain admin |
| 5 | **Not reachable from the internet**; firewall allows 1433 only from app servers and admin hosts |
| 6 | **Force encryption** of connections with a valid certificate |
| 7 | Encrypt **backups** (and consider TDE for data at rest) |
| 8 | Keep **xp_cmdshell**, OLE Automation and other surface features **off** |
| 9 | Apply **cumulative updates** and security updates |
| 10 | **Audit** failed logins and permission changes; send to the SIEM |

## Check

```sql run
-- Is sa enabled? Is xp_cmdshell on?
SELECT name, is_disabled FROM sys.server_principals WHERE sid = 0x01;
SELECT name, value_in_use FROM sys.configurations WHERE name IN ('xp_cmdshell', 'Ole Automation Procedures', 'remote admin connections');
```

```sql run
-- Logins with sysadmin
SELECT m.name FROM sys.server_role_members rm
JOIN sys.server_principals r ON r.principal_id = rm.role_principal_id
JOIN sys.server_principals m ON m.principal_id = rm.member_principal_id
WHERE r.name = 'sysadmin';
```

```sql extract
-- Disable sa and xp_cmdshell
ALTER LOGIN [sa] DISABLE;
EXEC sp_configure 'show advanced options', 1; RECONFIGURE;
EXEC sp_configure 'xp_cmdshell', 0; RECONFIGURE;
```

## Pitfalls

- Some old applications log in as `sa`. Find them in the logs before disabling it.
- `BUILTIN\Administrators` as sysadmin (old installs) gives every local admin full control: remove it if present.
- Developers' convenience permissions tend to stay forever: review sysadmin members every quarter.

Related: [Useful T-SQL admin queries](../commands/tsql-admin.html) · [SQL Server basics](../learn/sql-server-basics.html)
