<#
.SYNOPSIS
    Searches every zone of a Windows DNS server for records whose name or data matches a text or an IP, and flags stale dynamic records.

.DESCRIPTION
    Read-only. "Which records still point to 10.10.20.15?" before you re-use an IP, or
    "where is clx-old-app registered?" before you decommission it. The script:
    - walks all primary zones (forward and reverse) of the DNS server, auto-created zones excluded
    - matches the record name (hostname) and the record data (IP, alias target, MX host, SRV target)
    - shows the timestamp of dynamic records. Records with no timestamp are static.
      Dynamic records older than -StaleDays are flagged: scavenging should remove them,
      if it is enabled on the zone and on the server.

    Requirements:
    DnsServer module (RSAT DNS Server Tools). Read rights on the DNS server (DnsAdmins not required for reading).

.EXAMPLE
    .\Find-ClxDnsRecord.ps1 -DnsServer CLX-DC01 -Search 10.10.20.15

.EXAMPLE
    .\Find-ClxDnsRecord.ps1 -DnsServer CLX-DC01 -Search clx-old-app -Type A, CNAME

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string]   $DnsServer = $env:COMPUTERNAME,
    [Parameter(Mandatory)] [string] $Search,
    [string[]] $Type      = @('A', 'AAAA', 'CNAME', 'PTR', 'MX', 'SRV', 'NS', 'TXT'),
    [int]      $StaleDays = 30,
    [string]   $OutFile   = "$env:TEMP\clx-dns-search.csv"
)

Import-Module DnsServer -ErrorAction Stop

function Get-RecordData($r) {
    $d = $r.RecordData
    switch ($r.RecordType) {
        'A'     { $d.IPv4Address.IPAddressToString }
        'AAAA'  { $d.IPv6Address.IPAddressToString }
        'CNAME' { $d.HostNameAlias }
        'PTR'   { $d.PtrDomainName }
        'MX'    { "$($d.Preference) $($d.MailExchange)" }
        'SRV'   { "$($d.Priority) $($d.Weight) $($d.Port) $($d.DomainName)" }
        'NS'    { $d.NameServer }
        'TXT'   { $d.DescriptiveText }
        default { "$d" }
    }
}

# In-addr.arpa form of an IPv4 (10.10.20.15 -> 15.20.10.10) to also match PTR names
$rev = $null
if ($Search -match '^\d{1,3}(\.\d{1,3}){3}$') { $o = $Search.Split('.'); $rev = "$($o[3]).$($o[2]).$($o[1]).$($o[0])" }

$zones  = Get-DnsServerZone -ComputerName $DnsServer | Where-Object { -not $_.IsAutoCreated -and $_.ZoneType -eq 'Primary' -and $_.ZoneName -ne 'TrustAnchors' }
$cutoff = (Get-Date).AddDays(-$StaleDays)

$report = foreach ($z in $zones) {
    Get-DnsServerResourceRecord -ComputerName $DnsServer -ZoneName $z.ZoneName -ErrorAction SilentlyContinue |
        Where-Object { $_.RecordType -in $Type } | ForEach-Object {
            $data = "$(Get-RecordData $_)"
            $full = "$($_.HostName).$($z.ZoneName)"
            $hit  = ($_.HostName -like "*$Search*") -or ($data -like "*$Search*") -or ($rev -and $full -like "$rev.*")
            if (-not $hit) { return }
            [pscustomobject]@{
                Zone      = $z.ZoneName
                Name      = $_.HostName
                Type      = $_.RecordType
                Data      = $data
                TTL       = $_.TimeToLive
                Timestamp = $_.Timestamp
                Dynamic   = [bool]$_.Timestamp
                Stale     = [bool]($_.Timestamp -and $_.Timestamp -lt $cutoff)
            }
        }
}

if (-not $report) { Write-Host "Nothing matches '$Search' on $DnsServer."; return }
$report | Sort-Object Zone, Name | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$(@($report).Count) record(s). Report: $OutFile"
