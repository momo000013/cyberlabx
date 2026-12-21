<#
.SYNOPSIS
    Lists services set to start automatically that are not running.

.DESCRIPTION
    Read-only. A stopped "Automatic" service is often the first sign of a problem
    after a reboot or an update. Some services stop on purpose after starting
    (for example gupdate, sppsvc, RemoteRegistry, trigger-start services): add them
    to -Exclude for your environment.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. WinRM on remote targets.

.EXAMPLE
    .\Get-ClxStoppedAutoServices.ps1 -ComputerName CLX-EX01, CLX-DC01

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [string[]] $Exclude      = @('gupdate', 'sppsvc', 'RemoteRegistry', 'edgeupdate', 'MapsBroker', 'tiledatamodelsvc', 'WbioSrvc'),
    [string]   $OutFile      = "$env:TEMP\clx-stopped-auto-services.csv"
)

$report = foreach ($c in $ComputerName) {
    try {
        Get-CimInstance Win32_Service -Filter "StartMode = 'Auto' AND State <> 'Running'" -ComputerName $c -ErrorAction Stop |
            Where-Object { $_.Name -notin $Exclude } | ForEach-Object {
                [pscustomobject]@{
                    Computer    = $c
                    Name        = $_.Name
                    DisplayName = $_.DisplayName
                    State       = $_.State
                    ExitCode    = $_.ExitCode
                    Account     = $_.StartName
                }
            }
    } catch {
        [pscustomobject]@{ Computer = $c; Name = 'ERROR'; DisplayName = $_.Exception.Message }
    }
}

$report | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
