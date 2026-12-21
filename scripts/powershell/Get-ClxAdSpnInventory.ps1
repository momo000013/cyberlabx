<#
.SYNOPSIS
    Lists the accounts attackers look for first: user accounts with an SPN, accounts trusted for delegation, and accounts without Kerberos pre-authentication.

.DESCRIPTION
    Read-only. This is the blue-team view of what tools like Rubeus or PowerView enumerate.
    - User accounts with a servicePrincipalName can be Kerberoasted: anyone in the domain can ask
      for a service ticket and try to crack it offline. Long random passwords, or a gMSA, fix it.
    - Unconstrained delegation (TrustedForDelegation) lets a server reuse the TGT of anyone who
      connects. Only DCs should have it.
    - Constrained delegation (msDS-AllowedToDelegateTo) and protocol transition
      (TrustedToAuthForDelegation) must be reviewed.
    - DoesNotRequirePreAuth makes the account AS-REP roastable.
    - msDS-SupportedEncryptionTypes shows whether RC4 is still allowed.
    Domain controllers are left out of the unconstrained-delegation finding, because they need it.

    Requirements:
    ActiveDirectory module (RSAT).

.EXAMPLE
    .\Get-ClxAdSpnInventory.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $OutFile = "$env:TEMP\clx-ad-spn-delegation.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

# msDS-SupportedEncryptionTypes bit flags
function Get-EncTypes([int] $v) {
    if (-not $v) { return 'not set (domain default, RC4 possible)' }
    $n = @()
    if ($v -band 0x1)  { $n += 'DES-CBC-CRC' }
    if ($v -band 0x2)  { $n += 'DES-CBC-MD5' }
    if ($v -band 0x4)  { $n += 'RC4' }
    if ($v -band 0x8)  { $n += 'AES128' }
    if ($v -band 0x10) { $n += 'AES256' }
    $n -join ','
}

# Raw LDAP attributes only: Get-ADObject does not know the friendly names that Get-ADUser adds
$props = 'servicePrincipalName', 'msDS-AllowedToDelegateTo', 'msDS-SupportedEncryptionTypes', 'adminCount', 'pwdLastSet'

$filter = '(|(&(objectCategory=person)(objectClass=user)(servicePrincipalName=*))' +
          '(userAccountControl:1.2.840.113556.1.4.803:=524288)' +       # TRUSTED_FOR_DELEGATION
          '(userAccountControl:1.2.840.113556.1.4.803:=16777216)' +     # TRUSTED_TO_AUTH_FOR_DELEGATION
          '(msDS-AllowedToDelegateTo=*)' +
          '(userAccountControl:1.2.840.113556.1.4.803:=4194304))'       # DONT_REQ_PREAUTH

$report = Get-ADObject -LDAPFilter $filter -Properties ($props + 'objectClass', 'sAMAccountName', 'userAccountControl') | ForEach-Object {
    $uac   = [int]$_.userAccountControl
    $isDc  = ($uac -band 8192) -ne 0          # SERVER_TRUST_ACCOUNT
    $find  = @()
    if ($_.ObjectClass -eq 'user' -and $_.servicePrincipalName) { $find += 'Kerberoastable (user with SPN)' }
    if (($uac -band 524288) -and -not $isDc)  { $find += 'Unconstrained delegation' }
    if ($uac -band 16777216)                  { $find += 'Protocol transition (T2A4D)' }
    if ($_.'msDS-AllowedToDelegateTo')        { $find += 'Constrained delegation' }
    if ($uac -band 4194304)                   { $find += 'No Kerberos pre-auth (AS-REP roastable)' }
    if (-not $find) { return }
    [pscustomobject]@{
        Account         = $_.sAMAccountName
        Class           = $_.ObjectClass
        Enabled         = -not ($uac -band 2)
        Findings        = $find -join '; '
        SPNs            = ($_.servicePrincipalName -join ' ')
        DelegatesTo     = ($_.'msDS-AllowedToDelegateTo' -join ' ')
        Encryption      = Get-EncTypes $_.'msDS-SupportedEncryptionTypes'
        AdminCount      = $_.adminCount
        PasswordLastSet = if ($_.pwdLastSet -gt 0) { [datetime]::FromFileTime($_.pwdLastSet) } else { $null }
        DN              = $_.DistinguishedName
    }
}

if (-not $report) { Write-Host "Nothing found." -ForegroundColor Green; return }
$report | Sort-Object Findings | Format-Table Account, Class, Enabled, Findings, Encryption -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Accounts with AdminCount=1 and an SPN are the top priority. Report: $OutFile"
