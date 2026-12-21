<#
.SYNOPSIS
    Downloads the CISA Known Exploited Vulnerabilities (KEV) catalog and lists the entries added in the last N days, with your products highlighted, as CSV and HTML.

.DESCRIPTION
    Read-only. The KEV catalog lists vulnerabilities that are confirmed exploited in the wild.
    It is the best short list to decide what to patch first. The script:
    - downloads the official JSON feed
      https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json
    - keeps entries whose dateAdded is in the last -Days days
    - marks entries whose vendor, product or name matches one of -Watch (your stack, e.g.
      "Microsoft", "Fortinet", "VMware", "Veeam"), and entries used in ransomware campaigns
      (knownRansomwareCampaignUse = Known)
    - writes a CSV and a small HTML page with links to the NVD record of each CVE
    The dueDate field is the deadline CISA gives to US federal agencies; use it as a hint only.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7 (any OS). HTTPS access to www.cisa.gov (use -Proxy if needed).

.EXAMPLE
    .\Get-ClxKevReport.ps1 -Days 7 -Watch Microsoft, Fortinet, VMware, Veeam, Citrix

.EXAMPLE
    .\Get-ClxKevReport.ps1 -Days 30 -Proxy http://proxy.cyberlabx.lab:8080

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [int]      $Days    = 7,
    [string[]] $Watch   = @('Microsoft', 'VMware', 'Cisco', 'Fortinet', 'Citrix', 'Veeam', 'Sophos'),
    [string]   $Proxy,
    [string]   $OutFile = "$env:TEMP\clx-kev-report.csv"
)

$url = 'https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$p = @{ Uri = $url; UseBasicParsing = $true; ErrorAction = 'Stop' }
if ($Proxy) { $p.Proxy = $Proxy; $p.ProxyUseDefaultCredentials = $true }
$feed = Invoke-RestMethod @p

$since = (Get-Date).Date.AddDays(-$Days)
$report = $feed.vulnerabilities | Where-Object { [datetime]$_.dateAdded -ge $since } | ForEach-Object {
    $text = "$($_.vendorProject) $($_.product) $($_.vulnerabilityName)"
    $hit  = $Watch | Where-Object { $text -like "*$_*" }
    [pscustomobject]@{
        DateAdded  = [datetime]$_.dateAdded
        CVE        = $_.cveID
        Vendor     = $_.vendorProject
        Product    = $_.product
        Name       = $_.vulnerabilityName
        Ransomware = $_.knownRansomwareCampaignUse
        Watched    = ($hit -join ', ')
        DueDate    = $_.dueDate
        Action     = $_.requiredAction
        Summary    = $_.shortDescription
    }
} | Sort-Object @{ e = { [bool]$_.Watched }; Descending = $true }, DateAdded -Descending

Write-Host "KEV catalog $($feed.catalogVersion), $($feed.count) entries. Added in the last $Days day(s): $(@($report).Count)."
if (-not $report) { return }
$report | Format-Table DateAdded, CVE, Vendor, Product, Ransomware, Watched -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8

# Small HTML report: text is HTML-encoded, watched rows in bold
Add-Type -AssemblyName System.Web
$enc  = { param($s) [System.Web.HttpUtility]::HtmlEncode("$s") }
$rows = foreach ($r in $report) {
    $style = if ($r.Watched) { ' style="font-weight:bold;background:#fff4d6"' } else { '' }
    "<tr$style><td>$($r.DateAdded.ToString('yyyy-MM-dd'))</td><td><a href=""https://nvd.nist.gov/vuln/detail/$(& $enc $r.CVE)"">$(& $enc $r.CVE)</a></td>" +
    "<td>$(& $enc $r.Vendor)</td><td>$(& $enc $r.Product)</td><td>$(& $enc $r.Name)</td><td>$(& $enc $r.Ransomware)</td><td>$(& $enc $r.Summary)</td></tr>"
}
$html = "<!DOCTYPE html><html><head><meta charset=""utf-8""><title>KEV last $Days days</title>" +
        "<style>body{font-family:Segoe UI,Arial,sans-serif;font-size:13px}table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:4px 6px;vertical-align:top}th{background:#eee}</style></head><body>" +
        "<h2>CISA KEV: entries added since $($since.ToString('yyyy-MM-dd'))</h2><p>Source: $url</p>" +
        "<table><tr><th>Added</th><th>CVE</th><th>Vendor</th><th>Product</th><th>Name</th><th>Ransomware</th><th>Summary</th></tr>$($rows -join '')</table></body></html>"
$htmlFile = [IO.Path]::ChangeExtension($OutFile, '.html')
$html | Set-Content -LiteralPath $htmlFile -Encoding UTF8
Write-Host "Reports: $OutFile and $htmlFile"
