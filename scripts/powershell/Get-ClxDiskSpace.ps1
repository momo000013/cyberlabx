<#
.SYNOPSIS
    Reports free space on fixed disks and flags volumes under a threshold.

.DESCRIPTION
    Read-only. Queries Win32_LogicalDisk (fixed disks only) over CIM/WinRM.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. WinRM on remote targets.

.EXAMPLE
    .\Get-ClxDiskSpace.ps1 -ComputerName CLX-SRV01, CLX-SQL01 -MinFreePercent 15

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName   = @($env:COMPUTERNAME),
    [int]      $MinFreePercent = 10,                        # alert threshold
    [string]   $OutFile        = "$env:TEMP\clx-disk-space.csv"
)

$report = foreach ($c in $ComputerName) {
    try {
        Get-CimInstance -ClassName Win32_LogicalDisk -Filter 'DriveType = 3' -ComputerName $c -ErrorAction Stop | ForEach-Object {
            $pct = if ($_.Size) { [math]::Round($_.FreeSpace / $_.Size * 100, 1) } else { 0 }
            [pscustomobject]@{
                Computer    = $c
                Drive       = $_.DeviceID
                Label       = $_.VolumeName
                SizeGB      = [math]::Round($_.Size / 1GB, 1)
                FreeGB      = [math]::Round($_.FreeSpace / 1GB, 1)
                FreePercent = $pct
                Status      = if ($pct -lt $MinFreePercent) { 'LOW' } else { 'OK' }
            }
        }
    } catch {
        [pscustomobject]@{ Computer = $c; Drive = ''; Status = "ERROR: $($_.Exception.Message)" }
    }
}

$report | Sort-Object Status, FreePercent | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
