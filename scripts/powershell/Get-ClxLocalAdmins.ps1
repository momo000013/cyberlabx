<#
.SYNOPSIS
    Lists the members of the local Administrators group on one or more computers.

.DESCRIPTION
    Read-only. Finds the group by its SID (S-1-5-32-544) so it works on any language.
    Runs remotely through PowerShell remoting (WinRM).

    Requirements:
    Windows PowerShell 5.1. WinRM enabled on the targets, admin rights on them.

.EXAMPLE
    .\Get-ClxLocalAdmins.ps1 -ComputerName CLX-SRV01, CLX-SRV02

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
    Get-LocalGroupMember can fail on groups that contain orphaned SIDs; the script
    falls back to the ADSI method in that case.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [string]   $OutFile      = "$env:TEMP\clx-local-admins.csv"
)

$scriptBlock = {
    $group = Get-LocalGroup -SID 'S-1-5-32-544'
    try {
        Get-LocalGroupMember -Group $group -ErrorAction Stop |
            Select-Object @{n='Member';e={$_.Name}}, ObjectClass, PrincipalSource
    } catch {
        # Fallback: ADSI also lists orphaned SIDs
        ([ADSI]"WinNT://$env:COMPUTERNAME/$($group.Name),group").psbase.Invoke('Members') | ForEach-Object {
            [pscustomobject]@{ Member = $_.GetType().InvokeMember('AdsPath', 'GetProperty', $null, $_, $null); ObjectClass = ''; PrincipalSource = 'ADSI' }
        }
    }
}

$report = Invoke-Command -ComputerName $ComputerName -ScriptBlock $scriptBlock -ErrorAction Continue |
    Select-Object @{n='Computer';e={$_.PSComputerName}}, Member, ObjectClass, PrincipalSource

$report | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
