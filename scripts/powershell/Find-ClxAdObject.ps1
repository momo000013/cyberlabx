<#
.SYNOPSIS
    Finds users, groups, computers or contacts by any part of their name, login, e-mail, phone or description.

.DESCRIPTION
    Read-only. A helpdesk call often starts with a partial name or a phone number. This script
    searches several attributes at once with one LDAP query:
    name, sAMAccountName, displayName, givenName, sn, mail, proxyAddresses,
    userPrincipalName, telephoneNumber, mobile, description.

    The search text is escaped as RFC 4515 requires, so characters such as ( ) * \ in
    the input cannot change the meaning of the filter (no LDAP injection).

    Requirements:
    ActiveDirectory module (RSAT).

.EXAMPLE
    .\Find-ClxAdObject.ps1 -Text dupont

.EXAMPLE
    .\Find-ClxAdObject.ps1 -Text "+41 27" -Class user -OutFile C:\Reports\search.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Text,
    [ValidateSet('any', 'user', 'group', 'computer', 'contact')]
    [string] $Class = 'any',
    [string] $SearchBase,
    [string] $OutFile = "$env:TEMP\clx-ad-search.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

function ConvertTo-LdapValue([string] $s) {
    # RFC 4515: \ * ( ) and NUL must be written as \hh
    $sb = New-Object System.Text.StringBuilder
    foreach ($ch in $s.ToCharArray()) {
        switch ($ch) {
            '\'      { [void]$sb.Append('\5c') }
            '*'      { [void]$sb.Append('\2a') }
            '('      { [void]$sb.Append('\28') }
            ')'      { [void]$sb.Append('\29') }
            "`0"     { [void]$sb.Append('\00') }
            default  { [void]$sb.Append($ch) }
        }
    }
    $sb.ToString()
}

$v     = ConvertTo-LdapValue $Text
$attrs = 'name', 'sAMAccountName', 'displayName', 'givenName', 'sn', 'mail', 'proxyAddresses',
         'userPrincipalName', 'telephoneNumber', 'mobile', 'description'
$or    = ($attrs | ForEach-Object { "($_=*$v*)" }) -join ''
$cls   = switch ($Class) {
    'user'     { '(&(objectCategory=person)(objectClass=user))' }
    'group'    { '(objectClass=group)' }
    'computer' { '(objectClass=computer)' }
    'contact'  { '(objectClass=contact)' }
    default    { '(|(objectClass=user)(objectClass=group)(objectClass=contact))' }
}
$filter = "(&$cls(|$or))"
Write-Verbose "LDAP filter: $filter"

$p = @{ LDAPFilter = $filter; Properties = $attrs + 'objectClass', 'whenChanged' }
if ($SearchBase) { $p.SearchBase = $SearchBase }

$report = Get-ADObject @p | ForEach-Object {
    [pscustomobject]@{
        Class          = $_.ObjectClass
        Name           = $_.Name
        SamAccountName = $_.sAMAccountName
        DisplayName    = $_.displayName
        Mail           = $_.mail
        Phone          = $_.telephoneNumber
        Description    = ($_.description -join ' ')
        Changed        = $_.whenChanged
        DN             = $_.DistinguishedName
    }
}

if (-not $report) { Write-Host "No object matches '$Text'."; return }
$report | Sort-Object Class, Name | Format-Table Class, Name, SamAccountName, Mail, Phone -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$(@($report).Count) result(s). Report: $OutFile"
