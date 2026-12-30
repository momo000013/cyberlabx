---
title: "Credentials in scripts"
summary: "Stop putting passwords in scripts: Windows integrated auth, gMSA for scheduled tasks, SecretManagement vaults, DPAPI with Export-Clixml and its limits, and how to find the passwords that are already in your script folders."
tldr: "Best: no secret at all (integrated Windows auth or a gMSA). Next: a vault through SecretManagement. Export-Clixml is fine for one user on one machine. A password in clear text in a script, even \"read-only\", ends up in backups, Git and shared folders: rotate it."
verified: 2026-12-21
attack: [T1552.001, T1552.004]
sources:
  - {title: "Microsoft Learn · SecretManagement overview", url: "https://learn.microsoft.com/en-us/powershell/utility-modules/secretmanagement/overview"}
  - {title: "Microsoft Learn · Get started with the SecretStore module", url: "https://learn.microsoft.com/en-us/powershell/utility-modules/secretmanagement/get-started/using-secretstore"}
  - {title: "Microsoft Learn · Use SecretStore in automation", url: "https://learn.microsoft.com/en-us/powershell/utility-modules/secretmanagement/how-to/using-secrets-in-automation"}
  - {title: "Microsoft Learn · Set-SecretStoreConfiguration", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.secretstore/set-secretstoreconfiguration"}
  - {title: "Microsoft Learn · Group Managed Service Accounts overview", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/manage/group-managed-service-accounts/group-managed-service-accounts/group-managed-service-accounts-overview"}
  - {title: "Microsoft Learn · Export-Clixml", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/export-clixml"}
  - {title: "Microsoft Learn · SqlConnection.ConnectionString", url: "https://learn.microsoft.com/en-us/dotnet/api/system.data.sqlclient.sqlconnection.connectionstring"}
---

## Before you start

- You need: PowerShell 5.1 or later; domain rights to create a gMSA.
- Good to know: Searching for stored passwords only reads; replacing them changes scripts and scheduled tasks. Export-Clixml files open only for the same user on the same computer.

<div class="callout warn"><b>"It is only a read-only account" is not a reason.</b> A database account that can read logs can often write too, and it lets an attacker map your servers. Scripts get copied to shares, mailed to colleagues, pushed to Git and kept in backups for years. Assume any password written in a script is already known.</div>

## The order to follow

1. **No secret at all.** The script runs as an account Windows already authenticates: your own session, or a gMSA for unattended jobs. SQL Server, AD, WinRM, SMB and most Microsoft APIs accept this.
2. **A vault.** The secret lives in a vault (SecretStore, Azure Key Vault, a password manager with a SecretManagement extension) and the script asks for it by name.
3. **DPAPI file.** `Export-Clixml` of a credential, readable only by one user on one machine.
4. **Never:** a password in the script, in a parameter default, in a `.txt` next to it, or in a scheduled task argument.

## 1. Integrated Windows authentication

For SQL Server, ask for Windows authentication instead of a SQL login. The connection string then has no password:

```powershell extract
# Script extract: connection with the identity that runs the script
$cs = "Server=CLX-SQL01;Database=ClxReports;Integrated Security=True;Encrypt=True"
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
```

Give that identity only what it needs in the database (`db_datareader`, or `EXECUTE` on one procedure), not `db_owner`.

## 2. gMSA for scheduled tasks

A group Managed Service Account has a 120-character password that AD changes on its own every 30 days. Nobody knows it, and it cannot be used to log on interactively.

```powershell run
# Once per forest. The key is usable after up to 10 hours, to let it replicate to every DC.
Add-KdsRootKey -EffectiveImmediately
# Lab with a single DC only: backdate the key so it works at once
# Add-KdsRootKey -EffectiveTime ((Get-Date).AddHours(-10))

# Create the gMSA and say which servers may use it
New-ADServiceAccount -Name gmsa-clx-rep -DNSHostName gmsa-clx-rep.cyberlabx.lab `
    -PrincipalsAllowedToRetrieveManagedPassword GRP-CLX-ReportServers

# On the server that runs the job (member of GRP-CLX-ReportServers, after a reboot or klist purge)
Install-ADServiceAccount gmsa-clx-rep
Test-ADServiceAccount gmsa-clx-rep
```

```powershell run
# Scheduled task that runs as the gMSA. LogonType Password tells Windows to fetch the managed password itself.
$action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-NoProfile -File D:\Scripts\Get-ClxPatchStatus.ps1'
$trigger   = New-ScheduledTaskTrigger -Daily -At 06:07
$principal = New-ScheduledTaskPrincipal -UserId 'CYBERLABX\gmsa-clx-rep$' -LogonType Password
Register-ScheduledTask -TaskName 'CLX Patch status' -Action $action -Trigger $trigger -Principal $principal
```

The task needs the "Log on as a batch job" right for the gMSA on that server.

## 3. SecretManagement and SecretStore

`Microsoft.PowerShell.SecretManagement` is one set of commands (`Get-Secret`, `Set-Secret`) in front of any vault. `Microsoft.PowerShell.SecretStore` is a local, encrypted vault for the current user.

```powershell run
Install-Module Microsoft.PowerShell.SecretManagement, Microsoft.PowerShell.SecretStore -Scope CurrentUser
Register-SecretVault -Name ClxVault -ModuleName Microsoft.PowerShell.SecretStore -DefaultVault
Set-Secret -Name vcenter-readonly -Secret (Get-Credential clx.vcread)
```

```powershell extract
# Script extract: the script only knows the name of the secret
$cred = Get-Secret -Name vcenter-readonly
Connect-VIServer CLX-VC01.cyberlabx.lab -Credential $cred
```

For an unattended job, the job must unlock the store. Microsoft's automation example keeps the store password in a DPAPI file and sets `-Interaction None` so the script never waits for a prompt. `-Authentication None` removes the store password entirely; Microsoft documents it as less secure and meant for testing, not for important secrets. For shared or server jobs, a central vault with an extension (Azure Key Vault, KeePass, a commercial password manager) is better.

## 4. Export-Clixml (DPAPI)

On Windows, `Export-Clixml` encrypts the password of a `PSCredential` with DPAPI. Only **the same user on the same computer** can read it back.

```powershell run
# Run once, as the account that will run the script, on the server that will run it
Get-Credential clx.svc | Export-Clixml D:\Scripts\clx-svc.cred.xml
```

```powershell extract
# Script extract
$cred = Import-Clixml D:\Scripts\clx-svc.cred.xml
```

Limits: anyone who can run code as that user on that machine can decrypt it, the file is useless on another server (good), and on Linux or macOS `Export-Clixml` does **not** encrypt the password, it only obfuscates it.

## What does not protect anything

| Seen in scripts | Why it does not help |
|---|---|
| `ConvertTo-SecureString "P@ss" -AsPlainText -Force` | The password is still in clear text in the file. |
| A key in the script to decrypt the password (`-Key`) | Whoever reads the script has the key too. |
| Base64 of the password | Encoding, not encryption. |
| "Username and password in clear text, as agreed with the team" | Agreement does not stop a leak. Rotate and move to a gMSA. |

## Find the passwords already in your scripts

```powershell run
# Lists lines that look like an embedded secret, in every script under a folder. It prints file and line only.
Get-ChildItem D:\Scripts -Recurse -Include *.ps1, *.psm1, *.vbs, *.bat, *.cmd, *.config, *.json, *.xml |
    Select-String -Pattern '(password|pwd|passwd|secret|apikey|token)\s*[=:]\s*["''][^"''$]{4,}', 'ConvertTo-SecureString\s+["'']' |
    Select-Object Path, LineNumber
```

For a Git repository, use a scanner that also reads the history, such as gitleaks or trufflehog. A password removed in the last commit is still in the previous ones: **rotate it**, rewriting history is not enough.
