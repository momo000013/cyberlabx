<#
.SYNOPSIS
    Shows the age of the KRBTGT password (and of each RODC krbtgt_NNNNN account), and whether it was changed on every DC, to plan a KRBTGT reset.

.DESCRIPTION
    Read-only. The KRBTGT account signs every Kerberos ticket of the domain. If its hash leaks,
    an attacker can forge "golden tickets" until the password is changed twice. Common guidance
    is to rotate it regularly (for example every 180 days) and twice, with at least the maximum
    ticket lifetime (10 hours by default) plus replication time between the two changes.
    The script reports, per domain:
    - pwdLastSet of krbtgt and of every krbtgt_NNNNN account used by read-only DCs
    - msDS-KeyVersionNumber (it goes up by one at each change)
    - the pwdLastSet seen on each DC: a DC that shows an older value has not replicated yet,
      so do not do the second reset before they all agree
    It changes nothing. To reset, use Microsoft's published KRBTGT reset script, in test mode first.

    Requirements:
    ActiveDirectory module (RSAT). Domain user rights are enough to read these attributes.

.EXAMPLE
    .\Get-ClxKrbtgtStatus.ps1

.EXAMPLE
    .\Get-ClxKrbtgtStatus.ps1 -MaxAgeDays 180

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [int]    $MaxAgeDays = 180,
    [string] $OutFile    = "$env:TEMP\clx-krbtgt-status.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

$report = foreach ($d in (Get-ADForest).Domains) {
    $pdc   = (Get-ADDomain -Server $d).PDCEmulator
    $accts = Get-ADUser -Server $pdc -LDAPFilter '(|(sAMAccountName=krbtgt)(sAMAccountName=krbtgt_*))' -Properties pwdLastSet, 'msDS-KeyVersionNumber'
    $dcs   = Get-ADDomainController -Filter * -Server $d
    foreach ($a in $accts) {
        $set = [datetime]::FromFileTime($a.pwdLastSet)
        $views = foreach ($dc in $dcs) {
            try { [datetime]::FromFileTime((Get-ADUser $a.DistinguishedName -Server $dc.HostName -Properties pwdLastSet -ErrorAction Stop).pwdLastSet) }
            catch { $null }
        }
        $behind = @($views | Where-Object { $_ -and $_ -lt $set }).Count
        $age = [int]((Get-Date) - $set).TotalDays
        [pscustomobject]@{
            Domain        = $d
            Account       = $a.SamAccountName
            PasswordSet   = $set
            AgeDays       = $age
            KeyVersion    = $a.'msDS-KeyVersionNumber'
            DCsBehind     = $behind
            Status        = if ($behind) { 'Replication pending' } elseif ($age -gt $MaxAgeDays) { "Older than $MaxAgeDays days" } else { 'OK' }
        }
    }
}

$report | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
