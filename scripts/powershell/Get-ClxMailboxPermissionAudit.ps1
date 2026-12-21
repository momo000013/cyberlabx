<#
.SYNOPSIS
    Lists explicit Full Access permissions granted on mailboxes.

.DESCRIPTION
    Read-only. Shows who has Full Access to which mailbox, ignoring inherited
    rights and the mailbox owner (NT AUTHORITY\SELF). Review it to find forgotten
    access after role changes or departures.

    Requirements:
    Exchange Management Shell, or ExchangeOnlineManagement (Connect-ExchangeOnline).

.EXAMPLE
    .\Get-ClxMailboxPermissionAudit.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
    Send As rights are not included: on-premises use Get-ADPermission, in Exchange
    Online use Get-RecipientPermission.
#>
[CmdletBinding()]
param(
    [string] $OutFile = "$env:TEMP\clx-mailbox-permissions.csv"
)

$report = Get-Mailbox -ResultSize Unlimited | ForEach-Object {
    $mbx = $_
    Get-MailboxPermission -Identity $mbx.Identity |
        Where-Object { -not $_.IsInherited -and $_.User -notlike 'NT AUTHORITY\SELF' -and $_.AccessRights -match 'FullAccess' -and -not $_.Deny } |
        ForEach-Object {
            [pscustomobject]@{
                Mailbox      = $mbx.DisplayName
                Address      = $mbx.PrimarySmtpAddress
                GrantedTo    = $_.User
                AccessRights = ($_.AccessRights -join ', ')
            }
        }
}

$report | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$($report.Count) explicit Full Access entries. Report: $OutFile"
