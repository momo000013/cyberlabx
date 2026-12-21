<#
.SYNOPSIS
    Lists every member (nested included) of the privileged Active Directory groups.

.DESCRIPTION
    Read-only. Groups are found by their well-known SID, so the script works whatever
    the language of the domain (Domain Admins, Enterprise Admins, Schema Admins,
    Administrators, Account/Server/Print/Backup Operators).
    Review the result regularly: every account here can take over the domain.

    Requirements:
    ActiveDirectory module (RSAT).

.EXAMPLE
    .\Get-ClxPrivilegedGroupMembers.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $OutFile = "$env:TEMP\clx-privileged-members.csv"
)
Import-Module ActiveDirectory -ErrorAction Stop

$domain    = Get-ADDomain
$forestDom = Get-ADDomain -Identity (Get-ADForest).RootDomain
# Well-known SIDs: domain-relative RIDs and BUILTIN groups
$sids = @(
    "$($domain.DomainSID)-512"       # Domain Admins
    "$($forestDom.DomainSID)-519"    # Enterprise Admins (forest root)
    "$($forestDom.DomainSID)-518"    # Schema Admins (forest root)
    'S-1-5-32-544'                   # Administrators
    'S-1-5-32-548'                   # Account Operators
    'S-1-5-32-549'                   # Server Operators
    'S-1-5-32-550'                   # Print Operators
    'S-1-5-32-551'                   # Backup Operators
)

$report = foreach ($sid in $sids) {
    $group = Get-ADGroup -Identity $sid -Server $domain.PDCEmulator -ErrorAction SilentlyContinue
    if (-not $group) { continue }                                 # e.g. Enterprise Admins in a child domain
    foreach ($m in Get-ADGroupMember -Identity $group -Recursive) {
        $u = if ($m.objectClass -eq 'user') { Get-ADUser $m -Properties Enabled, LastLogonDate, PasswordLastSet } else { $null }
        [pscustomobject]@{
            Group           = $group.Name
            Member          = $m.SamAccountName
            Type            = $m.objectClass
            Enabled         = $u.Enabled
            LastLogonDate   = $u.LastLogonDate
            PasswordLastSet = $u.PasswordLastSet
        }
    }
}

$report | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
