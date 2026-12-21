<#
.SYNOPSIS
    Lists, for every ESXi host, the server model, BIOS, ESXi build, and the driver and firmware versions of each NIC and storage adapter, to check against the VMware compatibility guide.

.DESCRIPTION
    Read-only. Before an ESXi upgrade, or when a NIC or HBA misbehaves, the first question is
    "which driver and firmware are we running?". The script uses esxcli through Get-EsxCli -V2:
    - network nic list / network nic get  : NIC driver, driver version, firmware version
    - storage core adapter list           : HBA and RAID adapters with their driver
    - system module get                   : version of each storage driver module
    plus the host model, BIOS version and ESXi version/build from the vSphere API.
    Compare the result with the Broadcom Compatibility Guide for your server model.

    Requirements:
    VMware PowerCLI (VMware.PowerCLI). Read-only role on vCenter is enough.

.EXAMPLE
    Connect-VIServer CLX-VC01.cyberlabx.lab
    .\Get-ClxEsxDriverFirmware.ps1

.EXAMPLE
    .\Get-ClxEsxDriverFirmware.ps1 -Cluster CLX-Cluster01

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $Cluster,
    [string] $OutFile = "$env:TEMP\clx-esx-driver-firmware.csv"
)

if (-not $global:DefaultVIServers) { throw 'Not connected. Run Connect-VIServer first.' }

$hosts = if ($Cluster) { Get-Cluster $Cluster | Get-VMHost } else { Get-VMHost }
$hosts = $hosts | Where-Object { $_.ConnectionState -in 'Connected', 'Maintenance' }

$report = foreach ($h in $hosts | Sort-Object Name) {
    $esx  = Get-EsxCli -VMHost $h -V2
    $hw   = $h.ExtensionData.Hardware
    $base = @{ Host = $h.Name; Model = "$($h.Manufacturer) $($h.Model)"; BIOS = $hw.BiosInfo.BiosVersion; ESXi = "$($h.Version) build $($h.Build)" }

    foreach ($n in $esx.network.nic.list.Invoke()) {
        $d = $esx.network.nic.get.Invoke(@{ nicname = $n.Name }).DriverInfo
        [pscustomobject]($base + @{ Type = 'NIC'; Device = $n.Name; Description = $n.Description; Driver = $d.Driver
                                     DriverVersion = $d.Version; Firmware = $d.FirmwareVersion; Link = "$($n.Link) $($n.Speed) Mb/s" })
    }
    foreach ($a in $esx.storage.core.adapter.list.Invoke()) {
        $ver = $null
        try { $ver = $esx.system.module.get.Invoke(@{ module = $a.Driver }).Version } catch {}
        [pscustomobject]($base + @{ Type = 'Storage'; Device = $a.HBAName; Description = $a.Description; Driver = $a.Driver
                                     DriverVersion = $ver; Firmware = $null; Link = $a.LinkState })
    }
}

$report | Select-Object Host, Type, Device, Driver, DriverVersion, Firmware, Description |
    Sort-Object Host, Type, Device | Format-Table -AutoSize
Write-Host 'Different driver versions for the same device type across hosts:'
$report | Group-Object Type, Driver | Where-Object { @($_.Group.DriverVersion | Select-Object -Unique).Count -gt 1 } |
    ForEach-Object { Write-Host ("  {0}: {1}" -f $_.Name, (($_.Group.DriverVersion | Select-Object -Unique) -join ' / ')) -ForegroundColor Yellow }
$report | Select-Object Host, Model, BIOS, ESXi, Type, Device, Description, Driver, DriverVersion, Firmware, Link |
    Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
