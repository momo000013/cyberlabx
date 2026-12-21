<#
.SYNOPSIS
    Finds a device on a Windows DHCP server by IP, MAC address or hostname, in leases and reservations of every scope.

.DESCRIPTION
    Read-only. You have a MAC from a switch port, an IP from a firewall log, or a hostname, and you
    want the matching lease. The script searches every IPv4 scope of the server:
    - active leases and reservations (Get-DhcpServerv4Lease, Get-DhcpServerv4Reservation)
    - MAC addresses in any notation (00:11:22..., 00-11-22..., 0011.2233.4455) are normalised
    It also flags leases in a BAD_ADDRESS state (address conflict detected by the server).

    Requirements:
    DhcpServer module (RSAT DHCP Server Tools). DHCP Users group membership is enough for reading.

.EXAMPLE
    .\Find-ClxDhcpLease.ps1 -DhcpServer CLX-DC01 -Search 00:50:56:aa:bb:cc

.EXAMPLE
    .\Find-ClxDhcpLease.ps1 -DhcpServer CLX-DC01 -Search printer

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $DhcpServer = $env:COMPUTERNAME,
    [Parameter(Mandatory)] [string] $Search,
    [string] $OutFile    = "$env:TEMP\clx-dhcp-search.csv"
)

Import-Module DhcpServer -ErrorAction Stop

$hex   = ($Search -replace '[^0-9a-fA-F]', '').ToLower()
$isMac = $hex.Length -ge 4 -and $hex.Length -le 12 -and $Search -match '[:\-\.]|^[0-9a-fA-F]{12}$'
function Test-Hit($ip, $mac, $name) {
    if ($isMac) { return (($mac -replace '[^0-9a-fA-F]', '').ToLower()).Contains($hex) }
    return ("$ip" -like "*$Search*") -or ("$name" -like "*$Search*")
}

$report = foreach ($s in Get-DhcpServerv4Scope -ComputerName $DhcpServer) {
    foreach ($l in Get-DhcpServerv4Lease -ComputerName $DhcpServer -ScopeId $s.ScopeId -AllLeases -ErrorAction SilentlyContinue) {
        if (-not (Test-Hit $l.IPAddress $l.ClientId $l.HostName)) { continue }
        [pscustomobject]@{ Kind = 'Lease'; Scope = "$($s.ScopeId) $($s.Name)"; IP = "$($l.IPAddress)"; MAC = $l.ClientId
                           HostName = $l.HostName; State = $l.AddressState; Expires = $l.LeaseExpiryTime; Description = $l.Description }
    }
    foreach ($r in Get-DhcpServerv4Reservation -ComputerName $DhcpServer -ScopeId $s.ScopeId -ErrorAction SilentlyContinue) {
        if (-not (Test-Hit $r.IPAddress $r.ClientId $r.Name)) { continue }
        [pscustomobject]@{ Kind = 'Reservation'; Scope = "$($s.ScopeId) $($s.Name)"; IP = "$($r.IPAddress)"; MAC = $r.ClientId
                           HostName = $r.Name; State = $r.Type; Expires = $null; Description = $r.Description }
    }
}

if (-not $report) { Write-Host "Nothing matches '$Search' on $DhcpServer."; return }
$report | Sort-Object IP | Format-Table Kind, Scope, IP, MAC, HostName, State, Expires -AutoSize
$bad = $report | Where-Object { $_.State -like '*Bad*' }
if ($bad) { Write-Host "BAD_ADDRESS entries: another device answered on that IP (conflict)." -ForegroundColor Yellow }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
