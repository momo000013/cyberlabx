<#
.SYNOPSIS
    Lists vCenter licenses with edition, capacity used versus total, expiration date and the assets each key is assigned to; keys are masked.

.DESCRIPTION
    Read-only. Reads the vSphere LicenseManager and LicenseAssignmentManager:
    - license name (edition), cost unit (CPU, core, instance), used / total, and expiration
      (evaluation and term licenses have one; perpetual ones show "Never")
    - which hosts, vCenter instances or solutions use each key
    License keys are masked: only the last 5 characters are shown, so the report can be
    shared without leaking a key.

    Requirements:
    VMware PowerCLI. A role with the Global.Licenses privilege (read).

.EXAMPLE
    .\Get-ClxVcenterLicenses.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $OutFile = "$env:TEMP\clx-vcenter-licenses.csv"
)

if (-not $global:DefaultVIServers) { throw 'Not connected. Run Connect-VIServer first.' }

function Hide-Key([string] $k) { if ($k.Length -gt 5) { ('*****-*****-*****-*****-' + $k.Substring($k.Length - 5)) } else { $k } }

$report = foreach ($vc in $global:DefaultVIServers) {
    $lm  = Get-View $vc.ExtensionData.Content.LicenseManager -Server $vc
    $lam = Get-View $lm.LicenseAssignmentManager -Server $vc
    $assigned = @{}
    foreach ($a in $lam.QueryAssignedLicenses($null)) {
        $k = $a.AssignedLicense.LicenseKey
        if (-not $assigned[$k]) { $assigned[$k] = @() }
        $assigned[$k] += $a.EntityDisplayName
    }
    foreach ($l in $lm.Licenses | Where-Object { $_.LicenseKey -ne '00000-00000-00000-00000-00000' }) {
        $exp = ($l.Properties | Where-Object Key -eq 'expirationDate').Value
        [pscustomobject]@{
            vCenter    = $vc.Name
            Name       = $l.Name
            Key        = Hide-Key $l.LicenseKey
            Unit       = $l.CostUnit
            Used       = $l.Used
            Total      = $l.Total
            Free       = if ($l.Total) { $l.Total - $l.Used } else { $null }
            Expires    = if ($exp) { $exp } else { 'Never' }
            AssignedTo = ($assigned[$l.LicenseKey] -join ', ')
        }
    }
}

$report | Format-Table vCenter, Name, Key, Unit, Used, Total, Expires -AutoSize
$soon = $report | Where-Object { $_.Expires -is [datetime] -and $_.Expires -lt (Get-Date).AddDays(60) }
if ($soon) { Write-Host 'Licenses expiring within 60 days:' -ForegroundColor Yellow; $soon | Format-Table Name, Key, Expires -AutoSize }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
