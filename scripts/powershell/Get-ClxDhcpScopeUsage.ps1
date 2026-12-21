<#
.SYNOPSIS
    Shows the usage of every IPv4 scope on Windows DHCP servers and flags nearly full scopes.

.DESCRIPTION
    Read-only. A full scope fails silently: new clients get no address (169.254.x.x).

    Requirements:
    DhcpServer module (RSAT DHCP tools). Read rights on the DHCP servers (DHCP Users group).

.EXAMPLE
    .\Get-ClxDhcpScopeUsage.ps1 -DhcpServer CLX-DHCP01 -WarnPercent 85

.EXAMPLE
    .\Get-ClxDhcpScopeUsage.ps1 -AllAuthorized
    Checks every DHCP server authorised in Active Directory.

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $DhcpServer  = @('CLX-DHCP01'),
    [switch]   $AllAuthorized,
    [int]      $WarnPercent = 85,
    [string]   $OutFile     = "$env:TEMP\clx-dhcp-scopes.csv"
)
Import-Module DhcpServer -ErrorAction Stop
if ($AllAuthorized) { $DhcpServer = (Get-DhcpServerInDC).DnsName }

$report = foreach ($srv in $DhcpServer) {
    $scopes = Get-DhcpServerv4Scope -ComputerName $srv
    foreach ($s in Get-DhcpServerv4ScopeStatistics -ComputerName $srv) {
        $scope = $scopes | Where-Object ScopeId -eq $s.ScopeId
        [pscustomobject]@{
            Server   = $srv
            ScopeId  = $s.ScopeId
            Name     = $scope.Name
            State    = $scope.State
            InUse    = $s.InUse
            Free     = $s.Free
            Percent  = [math]::Round($s.PercentageInUse, 1)
            Status   = if ($s.PercentageInUse -ge $WarnPercent) { 'NEARLY FULL' } else { 'OK' }
        }
    }
}

$report | Sort-Object Percent -Descending | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
