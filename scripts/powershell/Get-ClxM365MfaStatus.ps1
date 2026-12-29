<#
.SYNOPSIS
    Reports who has registered multifactor authentication in Microsoft 365 (Microsoft Entra ID), with administrators first.

.DESCRIPTION
    Read-only. Reads the authentication methods registration report of Microsoft Graph
    (userRegistrationDetails) and writes one CSV row per user:
    - FAIL: an administrator without any strong method registered (IsMfaRegistered is false).
    - WARN: a user without a strong method registered, or a user who registered one that the
      authentication methods policy does not allow (IsMfaRegistered true, IsMfaCapable false).
    - OK: a strong method is registered and allowed by the policy.
    The columns also show whether the user can sign in without a password (passwordless capable),
    the registered methods and the default second-factor method.
    The report is built by Microsoft and can lag behind a change by some time (see LastUpdated in the summary line).
    It shows registration, not use: a registered user can still be allowed to sign in without MFA
    if no Conditional Access policy or security default asks for it.
    Guests are included unless you use -MembersOnly. Nothing is changed in the tenant.

    Requirements:
    Microsoft Graph PowerShell SDK (module Microsoft.Graph.Reports). Sign in first:
    Connect-MgGraph -Scopes AuditLog.Read.All
    The signed-in account needs a suitable Entra role (for example Reports Reader, Security Reader or Global Reader).
    The registration report needs Microsoft Entra ID P1 or P2.

.PARAMETER MembersOnly
    Leave out guest accounts.

.PARAMETER OutFile
    CSV report. Default: clx-m365-mfa-status.csv in the temp folder.

.EXAMPLE
    .\Get-ClxM365MfaStatus.ps1

.EXAMPLE
    .\Get-ClxM365MfaStatus.ps1 -MembersOnly -OutFile C:\Temp\mfa.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [switch] $MembersOnly,
    [string] $OutFile = "$env:TEMP\clx-m365-mfa-status.csv"
)

if (-not (Get-MgContext)) { throw 'Not connected. Run Connect-MgGraph -Scopes AuditLog.Read.All first (see the help of this script).' }

$all = @(Get-MgReportAuthenticationMethodUserRegistrationDetail -All)
if ($MembersOnly) { $all = @($all | Where-Object { "$($_.UserType)" -ne 'guest' }) }

$rows = foreach ($u in $all) {
    $status = 'OK'
    $note = 'Strong method registered and allowed by the policy'
    if (-not $u.IsMfaRegistered) {
        if ($u.IsAdmin) { $status = 'FAIL'; $note = 'Administrator without a strong method registered' }
        else            { $status = 'WARN'; $note = 'No strong method registered' }
    } elseif (-not $u.IsMfaCapable) {
        $status = 'WARN'
        $note = 'Strong method registered, but not allowed by the authentication methods policy'
    }
    [pscustomobject]@{
        Status             = $status
        UserPrincipalName  = $u.UserPrincipalName
        DisplayName        = $u.UserDisplayName
        UserType           = "$($u.UserType)"
        IsAdmin            = [bool]$u.IsAdmin
        MfaRegistered      = [bool]$u.IsMfaRegistered
        MfaCapable         = [bool]$u.IsMfaCapable
        PasswordlessCapable = [bool]$u.IsPasswordlessCapable
        DefaultMethod      = "$($u.UserPreferredMethodForSecondaryAuthentication)"
        Methods            = (@($u.MethodsRegistered) -join ' ')
        Note               = $note
    }
}

$rank = @{ FAIL = 0; WARN = 1; OK = 2 }
$report = @($rows | Sort-Object @{ Expression = { $rank[$_.Status] } }, @{ Expression = { -not $_.IsAdmin } }, UserPrincipalName)
$report | Where-Object Status -ne 'OK' | Select-Object -First 30 | Format-Table Status, UserPrincipalName, IsAdmin, Note -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8

$total = $report.Count
$registered = @($report | Where-Object MfaRegistered).Count
$pct = 0
if ($total -gt 0) { $pct = [math]::Round(100 * $registered / $total) }
$adminsNo = @($report | Where-Object Status -eq 'FAIL').Count
$last = ($all | Where-Object LastUpdatedDateTime | Sort-Object LastUpdatedDateTime -Descending | Select-Object -First 1).LastUpdatedDateTime
Write-Host ("Users: $total. MFA registered: $registered ($pct%). Administrators without MFA: $adminsNo. LastUpdated: $last. Report: $OutFile")
