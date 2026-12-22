---
title: "Microsoft Graph PowerShell for admins"
summary: "Microsoft Graph PowerShell SDK for Microsoft 365 and Entra ID: connect with the right scopes, users, groups, licenses, sign-in methods, devices, audit and sign-in logs, and app-only automation."
tldr: "The Microsoft Graph PowerShell SDK replaces the retired MSOnline and AzureAD modules. Connect-MgGraph with only the scopes you need, then use Get-Mg* commands. For scheduled scripts use an app registration with a certificate, never a user password."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Microsoft Graph PowerShell overview", url: "https://learn.microsoft.com/en-us/powershell/microsoftgraph/overview"}
  - {title: "Microsoft Learn · Install the Microsoft Graph PowerShell SDK", url: "https://learn.microsoft.com/en-us/powershell/microsoftgraph/installation"}
  - {title: "Microsoft Learn · Authentication module cmdlets", url: "https://learn.microsoft.com/en-us/powershell/microsoftgraph/authentication-commands"}
  - {title: "Microsoft Learn · Find-MgGraphCommand", url: "https://learn.microsoft.com/en-us/powershell/microsoftgraph/find-mg-graph-command"}
  - {title: "Microsoft Learn · Microsoft Graph permissions reference", url: "https://learn.microsoft.com/en-us/graph/permissions-reference"}
---

## Before you start

- You need: PowerShell 7 (or Windows PowerShell 5.1), the module (`Install-Module Microsoft.Graph -Scope CurrentUser`) and an account that can consent to the scopes you ask for.
- Good to know: `Get-Mg*` only reads. `Update-`, `Remove-` and `Set-` change the tenant. Scopes ask for permission; your Entra role still limits what you can do.

## Commands

:::cards
## Connect
Connect-MgGraph -Scopes "User.Read.All","Group.Read.All" — interactive sign-in with read scopes
Get-MgContext — who you are, tenant and scopes
Find-MgGraphCommand -Command Get-MgUser | Select-Object -First 1 -ExpandProperty Permissions — scopes a command needs
Disconnect-MgGraph — sign out
## Users
Get-MgUser -UserId user@cyberlabx.lab — one user
Get-MgUser -All -Property DisplayName,UserPrincipalName,AccountEnabled,SignInActivity | Select-Object DisplayName,UserPrincipalName,AccountEnabled,@{n='LastSignIn';e={$_.SignInActivity.LastSignInDateTime}} — all users with last sign-in (needs AuditLog.Read.All)
Get-MgUser -Filter "accountEnabled eq false" -All — disabled accounts
Update-MgUser -UserId user@cyberlabx.lab -AccountEnabled:$false — block sign-in
Revoke-MgUserSignInSession -UserId user@cyberlabx.lab — revoke refresh tokens (force sign-in again)
## Groups
Get-MgGroup -Filter "displayName eq 'GRP-CLX-Finance'" — find a group
Get-MgGroupMember -GroupId <id> -All — members
New-MgGroupMember -GroupId <id> -DirectoryObjectId <userId> — add a member
## Licenses
Get-MgSubscribedSku | Select-Object SkuPartNumber, ConsumedUnits, @{n='Total';e={$_.PrepaidUnits.Enabled}} — licenses bought and used
Get-MgUserLicenseDetail -UserId user@cyberlabx.lab — licenses of a user
## Authentication methods
Get-MgUserAuthenticationMethod -UserId user@cyberlabx.lab — registered MFA methods
Get-MgReportAuthenticationMethodUserRegistrationDetail -All — MFA registration report for all users
## Devices and logs
Get-MgDevice -All | Select-Object DisplayName, OperatingSystem, ApproximateLastSignInDateTime — devices in Entra ID
Get-MgAuditLogSignIn -Filter "userPrincipalName eq 'user@cyberlabx.lab'" -Top 20 — last sign-ins of a user
Get-MgAuditLogDirectoryAudit -Top 50 — last directory changes
## Raw requests
Invoke-MgGraphRequest -Method GET -Uri "https://graph.microsoft.com/v1.0/organization" — call any Graph endpoint
:::

## App-only (scheduled scripts)

1. Create an app registration in Entra ID, add **application** permissions (for example `User.Read.All`), grant admin consent.
2. Upload a certificate public key to the app; keep the private key in the certificate store of the server that runs the script.
3. Connect without a user:

```powershell extract
Connect-MgGraph -ClientId "<app id>" -TenantId "<tenant id>" -CertificateThumbprint "<thumbprint>"
```

## Pitfalls

- `-All` is needed to get more than the first page of results (100 by default for many commands).
- Some properties are only returned when you name them with `-Property` (for example `SignInActivity`).
- The `beta` commands (`Get-MgBetaUser`) use the beta API: they can change without notice. Use v1.0 for production scripts.
- Ask for the smallest scopes. `Directory.ReadWrite.All` on a daily script is far more than it needs.

## Related scripts and tools

- [Entra Connect Sync and Cloud Sync](../learn/entra-connect.html) and [Exchange Online](../learn/exchange-online.html).
- [Credentials in scripts](../harden/script-credentials.html): how to store the certificate safely.
