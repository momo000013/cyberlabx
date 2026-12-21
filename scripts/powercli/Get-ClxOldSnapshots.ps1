<#
.SYNOPSIS
    Lists VMware snapshots older than N days, with their size.

.DESCRIPTION
    Read-only. Old snapshots grow without limit, slow the VM down and can fill a
    datastore. A snapshot is not a backup: review and remove them after changes.

    Requirements:
    VMware PowerCLI (Install-Module VMware.PowerCLI). Read-only role on vCenter is enough.

.EXAMPLE
    .\Get-ClxOldSnapshots.ps1 -VCenter CLX-VC01.cyberlabx.lab -Days 3

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
    Credentials are asked at run time: never store them in the script.
#>
[CmdletBinding()]
param(
    [string] $VCenter = 'CLX-VC01.cyberlabx.lab',
    [int]    $Days    = 3,
    [string] $OutFile = "$env:TEMP\clx-old-snapshots.csv"
)
Import-Module VMware.VimAutomation.Core -ErrorAction Stop

$conn = Connect-VIServer -Server $VCenter -Credential (Get-Credential -Message "vCenter account") -ErrorAction Stop
try {
    $limit  = (Get-Date).AddDays(-$Days)
    $report = Get-VM | Get-Snapshot | Where-Object Created -lt $limit | ForEach-Object {
        [pscustomobject]@{
            VM          = $_.VM.Name
            Snapshot    = $_.Name
            Description = $_.Description
            Created     = $_.Created
            AgeDays     = [int]((Get-Date) - $_.Created).TotalDays
            SizeGB      = [math]::Round($_.SizeGB, 1)
        }
    }
    $report | Sort-Object AgeDays -Descending | Format-Table -AutoSize
    $report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
    Write-Host "$($report.Count) snapshot(s) older than $Days days. Report: $OutFile"
} finally {
    Disconnect-VIServer -Server $conn -Confirm:$false
}
