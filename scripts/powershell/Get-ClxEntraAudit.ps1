<#
.SYNOPSIS
    Read-only Microsoft Entra ID review: members of privileged roles, users without MFA registered, Conditional Access policies.

.DESCRIPTION
    Read-only. Uses Microsoft Graph PowerShell and writes three lists:
    - members of the activated directory roles whose name ends in Administrator
    - users who have not registered a multifactor method
    - Conditional Access policies and their state (enabled, disabled, report-only)
    Eligible (not activated) role assignments of Privileged Identity Management are not listed.

    Requirements:
    Microsoft Graph PowerShell SDK. Sign in first:
    Connect-MgGraph -Scopes RoleManagement.Read.Directory, AuditLog.Read.All, Policy.Read.All
    The registration report needs a suitable Entra role (for example Reports Reader or Security Reader)
    and Microsoft Entra ID P1 or P2.

.EXAMPLE
    .\Get-ClxEntraAudit.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $OutFolder = "$env:TEMP"
)

if (-not (Get-MgContext)) { throw 'Not connected. Run Connect-MgGraph first (see the help of this script).' }

$admins = foreach ($role in Get-MgDirectoryRole -All | Where-Object { $_.DisplayName -like '*Administrator' }) {
    foreach ($m in Get-MgDirectoryRoleMember -DirectoryRoleId $role.Id -All) {
        $p = $m.AdditionalProperties
        [pscustomobject]@{
            Role = $role.DisplayName
            Name = $p['displayName']
            Account = $p['userPrincipalName']
            Type = "$($p['@odata.type'])" -replace '#microsoft.graph.', ''
        }
    }
}

$noMfa = @(Get-MgReportAuthenticationMethodUserRegistrationDetail -All | Where-Object { -not $_.IsMfaRegistered } |
    Select-Object UserPrincipalName, UserDisplayName, UserType, IsAdmin)

$policies = @(Get-MgIdentityConditionalAccessPolicy -All | Select-Object DisplayName, State, ModifiedDateTime)

Write-Host "`n== Privileged role members =="
$admins | Sort-Object Role, Name | Format-Table -AutoSize
Write-Host "== Users without MFA registered: $($noMfa.Count) ($(@($noMfa | Where-Object IsAdmin).Count) admin) =="
Write-Host "`n== Conditional Access policies =="
$policies | Sort-Object State, DisplayName | Format-Table -AutoSize

$admins   | Export-Csv (Join-Path $OutFolder 'clx-entra-admins.csv') -NoTypeInformation -Encoding UTF8
$noMfa    | Export-Csv (Join-Path $OutFolder 'clx-entra-no-mfa.csv') -NoTypeInformation -Encoding UTF8
$policies | Export-Csv (Join-Path $OutFolder 'clx-entra-conditional-access.csv') -NoTypeInformation -Encoding UTF8
Write-Host "Reports in: $OutFolder"
