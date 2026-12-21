<#
.SYNOPSIS
    Morning health check of an on-premises Exchange organisation: databases, DAG copies, backups, queues, services, component states, certificates and health-check URLs.

.DESCRIPTION
    Read-only. One run gives a list of OK / WARN / FAIL lines:
    - every mailbox database mounted, and its last full or incremental backup (-BackupHours)
    - every DAG copy healthy, with copy and replay queue lengths (-QueueMax)
    - transport queues longer than -QueueMax messages
    - Test-ServiceHealth: required Exchange services running
    - Get-ServerComponentState: any component not Active (a server left in maintenance mode)
    - Exchange certificates that expire within -CertDays days
    - https://<server>/<vdir>/healthcheck.htm for owa, ecp, ews, mapi, Microsoft-Server-ActiveSync,
      Autodiscover and oab. These are the pages load balancers probe; a 200 means the
      protocol is up on that server.
    Exit code: 0 all OK, 1 at least one WARN, 2 at least one FAIL (useful for a monitoring tool).

    Requirements:
    Exchange Management Shell (Exchange 2016 / 2019 / SE), View-Only Organization Management or more.

.EXAMPLE
    .\Test-ClxExchangeHealth.ps1

.EXAMPLE
    .\Test-ClxExchangeHealth.ps1 -Server CLX-EX01, CLX-EX02 -BackupHours 26 -SkipUrls

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $Server,
    [int]      $BackupHours = 26,
    [int]      $QueueMax    = 100,
    [int]      $CertDays    = 30,
    [switch]   $SkipUrls,
    [string]   $OutFile     = "$env:TEMP\clx-exchange-health.csv"
)

$results = New-Object System.Collections.Generic.List[object]
function Add-Result($level, $area, $target, $text) {
    $results.Add([pscustomobject]@{ Level = $level; Area = $area; Target = $target; Detail = $text })
}

if (-not $Server) { $Server = (Get-ExchangeServer | Where-Object { $_.ServerRole -match 'Mailbox' }).Name }

# Databases: mounted + backup age
foreach ($db in Get-MailboxDatabase -Status) {
    if (-not $db.Mounted) { Add-Result FAIL 'Database' $db.Name "Not mounted (active on $($db.MountedOnServer))" }
    $last = @($db.LastFullBackup, $db.LastIncrementalBackup, $db.LastDifferentialBackup) | Where-Object { $_ } | Sort-Object -Descending | Select-Object -First 1
    if (-not $last) { Add-Result WARN 'Backup' $db.Name 'No backup recorded' }
    elseif ($last -lt (Get-Date).AddHours(-$BackupHours)) { Add-Result WARN 'Backup' $db.Name "Last backup $last" }
    else { Add-Result OK 'Backup' $db.Name "Last backup $last" }
}

# DAG copies
foreach ($s in $Server) {
    foreach ($c in Get-MailboxDatabaseCopyStatus -Server $s -ErrorAction SilentlyContinue) {
        $lvl = if ($c.Status -notin 'Mounted', 'Healthy') { 'FAIL' }
               elseif ($c.ContentIndexState -notin 'Healthy', 'NotApplicable', $null -or $c.CopyQueueLength -gt $QueueMax -or $c.ReplayQueueLength -gt $QueueMax) { 'WARN' }
               else { 'OK' }
        Add-Result $lvl 'DAG copy' $c.Name "Status=$($c.Status) Copy=$($c.CopyQueueLength) Replay=$($c.ReplayQueueLength) Index=$($c.ContentIndexState)"
    }
}

foreach ($s in $Server) {
    # Transport queues
    try {
        $q = Get-Queue -Server $s -ErrorAction Stop | Where-Object { $_.MessageCount -gt $QueueMax -or $_.Status -eq 'Retry' }
        if ($q) { $q | ForEach-Object { Add-Result WARN 'Queue' "$s $($_.Identity)" "$($_.MessageCount) msg, status $($_.Status), $($_.LastError)" } }
        else { Add-Result OK 'Queue' $s "No queue over $QueueMax and none in Retry" }
    } catch { Add-Result FAIL 'Queue' $s $_.Exception.Message }

    # Services
    foreach ($h in Test-ServiceHealth -Server $s -ErrorAction SilentlyContinue) {
        if ($h.RequiredServicesRunning) { Add-Result OK 'Services' "$s $($h.Role)" 'All required services running' }
        else { Add-Result FAIL 'Services' "$s $($h.Role)" "Stopped: $($h.ServicesNotRunning -join ', ')" }
    }

    # Component states (maintenance mode leaves components Inactive)
    $inactive = Get-ServerComponentState -Identity $s | Where-Object { $_.State -ne 'Active' -and $_.Component -notin 'ForwardSyncDaemon', 'ProvisioningRps' }
    if ($inactive) { Add-Result WARN 'Components' $s "Not active: $($inactive.Component -join ', ')" }
    else { Add-Result OK 'Components' $s 'All components active' }

    # Certificates bound to services
    foreach ($cert in Get-ExchangeCertificate -Server $s | Where-Object { $_.Services -ne 'None' }) {
        $left = [int]($cert.NotAfter - (Get-Date)).TotalDays
        $lvl = if ($left -lt 0) { 'FAIL' } elseif ($left -lt $CertDays) { 'WARN' } else { 'OK' }
        Add-Result $lvl 'Certificate' "$s $($cert.Thumbprint.Substring(0,8))" "$($cert.Subject) expires $($cert.NotAfter.ToString('yyyy-MM-dd')) ($left days), services $($cert.Services)"
    }

    # Health-check pages
    if (-not $SkipUrls) {
        $fqdn = (Get-ExchangeServer $s).Fqdn
        foreach ($v in 'owa', 'ecp', 'ews', 'mapi', 'Microsoft-Server-ActiveSync', 'Autodiscover', 'oab') {
            $u = "https://$fqdn/$v/healthcheck.htm"
            try {
                $r = Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 15 -ErrorAction Stop
                Add-Result OK 'URL' $u "HTTP $($r.StatusCode)"
            } catch { Add-Result FAIL 'URL' $u $_.Exception.Message }
        }
    }
}

$color = @{ OK = 'Green'; WARN = 'Yellow'; FAIL = 'Red' }
foreach ($r in $results | Sort-Object @{ e = { @{ FAIL = 0; WARN = 1; OK = 2 }[$_.Level] } }, Area) {
    Write-Host ("{0,-5} {1,-12} {2,-45} {3}" -f $r.Level, $r.Area, $r.Target, $r.Detail) -ForegroundColor $color[$r.Level]
}
$results | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
if ($results.Level -contains 'FAIL') { exit 2 } elseif ($results.Level -contains 'WARN') { exit 1 } else { exit 0 }
