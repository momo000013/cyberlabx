<#
.SYNOPSIS
    Checks whether a Windows machine is ready for the 2023 Secure Boot certificates that replace the 2011 Microsoft certificates.

.DESCRIPTION
    Read-only. Microsoft's original Secure Boot certificates from 2011 start expiring in 2026.
    Devices need the 2023 certificates in the UEFI KEK and DB, and a boot manager signed by the
    new CA. For each computer this script reports:
    - whether Secure Boot is on (Confirm-SecureBootUEFI)
    - whether these names are present in the firmware variables:
        KEK: Microsoft Corporation KEK 2K CA 2023
        DB : Windows UEFI CA 2023, Microsoft UEFI CA 2023, Microsoft Option ROM UEFI CA 2023
    - the servicing state Windows writes under
      HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing :
        UEFICA2023Status (NotStarted / InProgress / Updated) and UEFICA2023Error
    - the AvailableUpdates trigger value under HKLM\SYSTEM\CurrentControlSet\Control\SecureBoot
    It changes nothing. Deploying the update is described in Microsoft KB5068202
    (registry, Group Policy or Intune). Test on a few machines of each hardware model first:
    a firmware bug can stop a machine from booting.

    Requirements:
    Run as administrator on UEFI machines (BIOS/legacy machines report "Not UEFI").
    Remote targets: WinRM (Invoke-Command).

.EXAMPLE
    .\Test-ClxSecureBootCertificates.ps1

.EXAMPLE
    .\Test-ClxSecureBootCertificates.ps1 -ComputerName CLX-DC01, CLX-EX01, CLX-SQL01

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [string]   $OutFile      = "$env:TEMP\clx-secureboot-2023.csv"
)

$check = {
    $r = [ordered]@{ Computer = $env:COMPUTERNAME; SecureBoot = $null; KEK2023 = $null; WindowsUEFICA2023 = $null
                     MicrosoftUEFICA2023 = $null; OptionRomCA2023 = $null; Status = $null; Error = $null; AvailableUpdates = $null }
    try { $r.SecureBoot = Confirm-SecureBootUEFI -ErrorAction Stop }
    catch { $r.SecureBoot = 'Not UEFI or not supported'; return [pscustomobject]$r }

    function Test-Var($name, $text) {
        try { [Text.Encoding]::ASCII.GetString((Get-SecureBootUEFI -Name $name -ErrorAction Stop).Bytes) -match [regex]::Escape($text) }
        catch { 'Unreadable' }
    }
    $r.KEK2023             = Test-Var 'KEK' 'Microsoft Corporation KEK 2K CA 2023'
    $r.WindowsUEFICA2023   = Test-Var 'db'  'Windows UEFI CA 2023'
    $r.MicrosoftUEFICA2023 = Test-Var 'db'  'Microsoft UEFI CA 2023'
    $r.OptionRomCA2023     = Test-Var 'db'  'Microsoft Option ROM UEFI CA 2023'

    $sv = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\Servicing' -ErrorAction SilentlyContinue
    $sb = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot' -ErrorAction SilentlyContinue
    $r.Status = if ($sv.UEFICA2023Status) { $sv.UEFICA2023Status } else { 'Not reported (update not installed yet?)' }
    $r.Error  = $sv.UEFICA2023Error
    if ($null -ne $sb.AvailableUpdates) { $r.AvailableUpdates = '0x{0:X}' -f [int]$sb.AvailableUpdates }
    [pscustomobject]$r
}

$report = foreach ($c in $ComputerName) {
    try {
        if ($c -in $env:COMPUTERNAME, 'localhost', '.') { & $check }
        else { Invoke-Command -ComputerName $c -ScriptBlock $check -ErrorAction Stop | Select-Object * -ExcludeProperty PSComputerName, RunspaceId, PSShowComputerName }
    } catch { [pscustomobject]@{ Computer = $c; SecureBoot = "ERROR: $($_.Exception.Message)" } }
}

$report | Format-Table Computer, SecureBoot, KEK2023, WindowsUEFICA2023, MicrosoftUEFICA2023, Status, Error -AutoSize
$todo = @($report | Where-Object { $_.SecureBoot -eq $true -and ($_.KEK2023 -ne $true -or $_.WindowsUEFICA2023 -ne $true) })
if ($todo) { Write-Host "$($todo.Count) machine(s) still miss a 2023 certificate. See Microsoft KB5068202." -ForegroundColor Yellow }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
