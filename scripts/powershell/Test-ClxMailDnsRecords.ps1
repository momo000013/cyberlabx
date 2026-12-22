<#
.SYNOPSIS
    Checks the mail DNS records of one or more domains: MX, SPF, DMARC, DKIM and MTA-STS.

.DESCRIPTION
    Read-only. Queries DNS only and prints one line per check with OK, WARN or FAIL:
    - MX records
    - exactly one SPF record, and how it ends (-all, ~all, ?all, +all)
    - the DMARC policy (none, quarantine, reject) and whether a report address (rua) is set
    - a DKIM key for each selector given with -Selector
    - the MTA-STS TXT record

    Requirements:
    Windows PowerShell 5.1 with the DnsClient module (Resolve-DnsName).

.EXAMPLE
    .\Test-ClxMailDnsRecords.ps1 -Domain cyberlabx.lab -Selector selector1, selector2

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)] [string[]] $Domain,
    [string[]] $Selector = @(),
    [string]   $DnsServer,
    [string]   $OutFile = "$env:TEMP\clx-mail-dns.csv"
)

function Get-Txt($name) {
    $q = @{ Name = $name; Type = 'TXT'; ErrorAction = 'SilentlyContinue' }
    if ($DnsServer) { $q.Server = $DnsServer }
    @(Resolve-DnsName @q | Where-Object { $_.Strings } | ForEach-Object { -join $_.Strings })
}

$results = New-Object System.Collections.Generic.List[object]
function Add-Result($level, $domain, $check, $detail) {
    $results.Add([pscustomobject]@{ Level = $level; Domain = $domain; Check = $check; Detail = $detail })
}

foreach ($d in $Domain) {
    $q = @{ Name = $d; Type = 'MX'; ErrorAction = 'SilentlyContinue' }
    if ($DnsServer) { $q.Server = $DnsServer }
    $mx = @(Resolve-DnsName @q | Where-Object { $_.NameExchange })
    if ($mx) { Add-Result OK $d 'MX' (($mx | Sort-Object Preference | ForEach-Object { $_.NameExchange }) -join ', ') }
    else { Add-Result WARN $d 'MX' 'No MX record' }

    $spf = @(Get-Txt $d | Where-Object { $_ -match '^v=spf1( |$)' })
    if ($spf.Count -eq 0) { Add-Result FAIL $d 'SPF' 'No SPF record' }
    elseif ($spf.Count -gt 1) { Add-Result FAIL $d 'SPF' 'More than one SPF record (permanent error)' }
    elseif ($spf[0] -match '\s\+?all\s*$') { Add-Result FAIL $d 'SPF' "Allows everyone: $($spf[0])" }
    elseif ($spf[0] -match '\s[-~]all\s*$' -or $spf[0] -match 'redirect=') { Add-Result OK $d 'SPF' $spf[0] }
    else { Add-Result WARN $d 'SPF' "Does not end in -all or ~all: $($spf[0])" }

    $dmarc = @(Get-Txt "_dmarc.$d" | Where-Object { $_ -match '^v=DMARC1' })
    if ($dmarc.Count -ne 1) { Add-Result FAIL $d 'DMARC' "Expected one DMARC record, found $($dmarc.Count)" }
    else {
        $lvl = if ($dmarc[0] -match '(^|;)\s*p=(quarantine|reject)') { 'OK' } else { 'WARN' }
        Add-Result $lvl $d 'DMARC' $dmarc[0]
        if ($dmarc[0] -notmatch 'rua=') { Add-Result WARN $d 'DMARC' 'No aggregate report address (rua)' }
    }

    foreach ($s in $Selector) {
        $name = "$s._domainkey.$d"
        $key = @(Get-Txt $name | Where-Object { $_ -match '(^|;)\s*p=[A-Za-z0-9+/]' })
        if ($key) { Add-Result OK $d "DKIM $s" 'Public key published' }
        else { Add-Result FAIL $d "DKIM $s" "No key at $name" }
    }

    if (Get-Txt "_mta-sts.$d" | Where-Object { $_ -match '^v=STSv1' }) { Add-Result OK $d 'MTA-STS' 'TXT record present' }
    else { Add-Result WARN $d 'MTA-STS' 'Not published (optional)' }
}

$results | Format-Table Level, Domain, Check, Detail -AutoSize -Wrap
$results | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
