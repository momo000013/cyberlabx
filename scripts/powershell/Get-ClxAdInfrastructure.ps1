<#
.SYNOPSIS
    Gives a one-page picture of an Active Directory forest: FSMO roles, domain controllers, sites, subnets, trusts and replication health.

.DESCRIPTION
    Read-only. Run it when you take over an environment, before a migration, or when replication
    looks wrong. It answers the usual first questions in one run:
    - which DC holds which FSMO role (forest roles and per-domain roles)
    - every DC with its site, IP, OS, Global Catalog and read-only (RODC) flags
    - sites with no subnet, and subnets with no site (a common cause of slow logons)
    - trusts and their direction
    - replication partners whose last attempt failed, with the error

    The DC list is written to a CSV. Everything else is printed on screen.

    Requirements:
    ActiveDirectory module (RSAT). A normal domain user can read all of this.

.EXAMPLE
    .\Get-ClxAdInfrastructure.ps1

.EXAMPLE
    .\Get-ClxAdInfrastructure.ps1 -SkipReplication -OutFile C:\Reports\clx-dcs.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [switch] $SkipReplication,
    [string] $OutFile = "$env:TEMP\clx-ad-domain-controllers.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

$forest = Get-ADForest

Write-Host "`n== Forest $($forest.Name) (functional level $($forest.ForestMode))" -ForegroundColor Cyan
Write-Host "Schema master        : $($forest.SchemaMaster)"
Write-Host "Domain naming master : $($forest.DomainNamingMaster)"

foreach ($d in $forest.Domains) {
    $dom = Get-ADDomain -Server $d
    Write-Host "`n== Domain $d (functional level $($dom.DomainMode))" -ForegroundColor Cyan
    Write-Host "PDC emulator         : $($dom.PDCEmulator)"
    Write-Host "RID master           : $($dom.RIDMaster)"
    Write-Host "Infrastructure master: $($dom.InfrastructureMaster)"
}

# Every DC of every domain in the forest
$dcs = foreach ($d in $forest.Domains) {
    Get-ADDomainController -Filter * -Server $d | ForEach-Object {
        [pscustomobject]@{
            Name           = $_.HostName
            Domain         = $_.Domain
            Site           = $_.Site
            IPv4           = $_.IPv4Address
            OS             = $_.OperatingSystem
            GlobalCatalog  = $_.IsGlobalCatalog
            ReadOnly       = $_.IsReadOnly
            Roles          = ($_.OperationMasterRoles -join ', ')
        }
    }
}
Write-Host "`n== Domain controllers" -ForegroundColor Cyan
$dcs | Format-Table -AutoSize
$dcs | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8

# Sites and subnets
$sites   = Get-ADReplicationSite -Filter * -Properties Subnets
$subnets = Get-ADReplicationSubnet -Filter * -Properties Site

Write-Host "== Sites and subnets" -ForegroundColor Cyan
foreach ($s in $sites) {
    $n = @($s.Subnets).Count
    $color = if ($n -eq 0) { 'Yellow' } else { 'Gray' }
    Write-Host ("{0,-30} {1} subnet(s)" -f $s.Name, $n) -ForegroundColor $color
}
$orphans = $subnets | Where-Object { -not $_.Site }
if ($orphans) {
    Write-Host "`nSubnets with no site (clients there pick a random DC):" -ForegroundColor Yellow
    $orphans | ForEach-Object { Write-Host "  $($_.Name)" }
}

# Trusts
Write-Host "`n== Trusts" -ForegroundColor Cyan
$trusts = Get-ADTrust -Filter *
if ($trusts) {
    $trusts | Select-Object Name, Direction, TrustType, ForestTransitive, SelectiveAuthentication | Format-Table -AutoSize
} else { Write-Host "No trusts." }

# Replication: last attempt per partner, show only failures
if (-not $SkipReplication) {
    Write-Host "== Replication failures" -ForegroundColor Cyan
    $fail = foreach ($dc in $dcs) {
        try {
            Get-ADReplicationPartnerMetadata -Target $dc.Name -ErrorAction Stop |
                Where-Object { $_.LastReplicationResult -ne 0 } | ForEach-Object {
                    [pscustomobject]@{
                        Server      = $dc.Name
                        Partner     = ($_.Partner -replace '^CN=NTDS Settings,CN=([^,]+).*$', '$1')
                        Partition   = $_.Partition
                        LastSuccess = $_.LastReplicationSuccess
                        Result      = $_.LastReplicationResult
                    }
                }
        } catch {
            [pscustomobject]@{ Server = $dc.Name; Partner = 'UNREACHABLE'; Partition = ''; LastSuccess = ''; Result = $_.Exception.Message }
        }
    }
    if ($fail) { $fail | Format-Table -AutoSize } else { Write-Host "No failed replication link." -ForegroundColor Green }
    Write-Host "Tip: 'repadmin /replsummary' gives the same view from the command line."
}

Write-Host "`nDC list: $OutFile"
