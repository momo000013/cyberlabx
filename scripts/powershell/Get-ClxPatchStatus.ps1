<#
.SYNOPSIS
    Shows the patch state of Windows servers: pending reboot (and why), last update installed, last boot, and where Windows Update is pointed (WSUS or Microsoft).

.DESCRIPTION
    Read-only. A server that "has been patched" but never rebooted is not patched. For each
    computer the script checks the usual pending-reboot signals:
    - HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending
    - HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired
    - HKLM\SYSTEM\CurrentControlSet\Control\Session Manager  PendingFileRenameOperations
      (often set by installers; reported separately because it is noisy)
    - a pending computer rename
    It also reads the Windows Update policy (WUServer, UseWUServer, AUOptions) from
    HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate, the newest hotfix from
    Get-HotFix, and the last boot time.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. Remote targets: WinRM (Invoke-Command).

.EXAMPLE
    .\Get-ClxPatchStatus.ps1 -ComputerName (Get-Content .\servers.txt)

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [string]   $OutFile      = "$env:TEMP\clx-patch-status.csv"
)

$check = {
    $why = @()
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $why += 'CBS' }
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $why += 'WindowsUpdate' }
    $cn  = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName' -ErrorAction SilentlyContinue
    $cn2 = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\ComputerName\ComputerName' -ErrorAction SilentlyContinue
    if ($cn -and $cn2 -and $cn.ComputerName -ne $cn2.ComputerName) { $why += 'Rename' }
    $pfro = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name PendingFileRenameOperations -ErrorAction SilentlyContinue).PendingFileRenameOperations

    $wu  = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -ErrorAction SilentlyContinue
    $au  = Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -ErrorAction SilentlyContinue
    $src = if ($au.UseWUServer -eq 1 -and $wu.WUServer) { "WSUS $($wu.WUServer)" } else { 'Microsoft Update (no WSUS policy)' }
    $auo = switch ($au.AUOptions) { 2 { 'Notify download' } 3 { 'Auto download, notify install' } 4 { 'Auto download and schedule install' } 5 { 'Local admin chooses' } 7 { 'Auto download, notify install, notify restart' } default { 'Not set by policy' } }

    $hf   = Get-HotFix -ErrorAction SilentlyContinue | Where-Object InstalledOn | Sort-Object InstalledOn -Descending | Select-Object -First 1
    $os   = Get-CimInstance Win32_OperatingSystem
    [pscustomobject]@{
        Computer         = $env:COMPUTERNAME
        OS               = $os.Caption
        Build            = $os.Version
        LastBoot         = $os.LastBootUpTime
        UptimeDays       = [math]::Round(((Get-Date) - $os.LastBootUpTime).TotalDays, 1)
        RebootPending    = [bool]$why
        RebootReason     = $why -join ', '
        PendingFileOps   = [bool]$pfro
        LastHotfix       = $hf.HotFixID
        LastHotfixDate   = $hf.InstalledOn
        UpdateSource     = $src
        AUOptions        = $auo
    }
}

$report = foreach ($c in $ComputerName) {
    try {
        if ($c -in $env:COMPUTERNAME, 'localhost', '.') { & $check }
        else { Invoke-Command -ComputerName $c -ScriptBlock $check -ErrorAction Stop | Select-Object * -ExcludeProperty PSComputerName, RunspaceId, PSShowComputerName }
    } catch {
        [pscustomobject]@{ Computer = $c; OS = 'ERROR'; RebootReason = $_.Exception.Message }
    }
}

$report | Format-Table Computer, UptimeDays, RebootPending, RebootReason, LastHotfix, LastHotfixDate, UpdateSource -AutoSize
$n = @($report | Where-Object RebootPending).Count
if ($n) { Write-Host "$n computer(s) wait for a reboot." -ForegroundColor Yellow }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
