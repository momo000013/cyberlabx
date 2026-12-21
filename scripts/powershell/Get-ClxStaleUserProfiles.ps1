<#
.SYNOPSIS
    Reports local user profiles not used for N days, with their size, and removes them only when you add -Apply.

.DESCRIPTION
    Report by default. Old profiles fill C: on RDS hosts and shared PCs.
    The script reads Win32_UserProfile and skips, always:
    - special profiles (SYSTEM, LOCAL SERVICE, NETWORK SERVICE)
    - loaded profiles (the user is logged on, or a service uses it)
    - any account listed in -ExcludeUser (wildcards allowed, e.g. "svc-*", "clx.admin")
    LastUseTime can be updated by antivirus or backup scans touching NTUSER.DAT. The script
    therefore uses the newest of LastUseTime and the NTUSER.DAT write time, which is safer.

    With -Apply it deletes each stale profile through Win32_UserProfile (Remove-CimInstance),
    which removes both the folder and the ProfileList registry entry, like the System
    Properties dialog does. Deleting only the folder leaves a broken entry and the user gets
    a temporary profile at next logon. -Apply supports -WhatIf and -Confirm.

    Requirements:
    Run as administrator. Remote targets: WinRM (CIM over WS-Man).

.EXAMPLE
    .\Get-ClxStaleUserProfiles.ps1 -ComputerName CLX-RDS01 -Days 90

.EXAMPLE
    .\Get-ClxStaleUserProfiles.ps1 -ComputerName CLX-RDS01 -Days 180 -ExcludeUser "svc-*" -Apply -WhatIf

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [int]      $Days         = 90,
    [string[]] $ExcludeUser  = @('Administrator', 'Default*', 'Public'),
    [switch]   $SkipSize,
    [switch]   $Apply,
    [string]   $OutFile      = "$env:TEMP\clx-stale-profiles.csv"
)

$cutoff = (Get-Date).AddDays(-$Days)

$report = foreach ($c in $ComputerName) {
    try {
        $s = New-CimSession -ComputerName $c -ErrorAction Stop
    } catch { Write-Warning "$c : $($_.Exception.Message)"; continue }

    foreach ($p in Get-CimInstance -CimSession $s Win32_UserProfile -Filter 'Special = FALSE') {
        $user = Split-Path $p.LocalPath -Leaf
        if ($ExcludeUser | Where-Object { $user -like $_ }) { continue }

        $unc  = if ($c -in $env:COMPUTERNAME, 'localhost', '.') { $p.LocalPath } else { "\\$c\" + ($p.LocalPath -replace '^([A-Za-z]):', '$1$') }
        $hive = Get-Item -LiteralPath (Join-Path $unc 'NTUSER.DAT') -Force -ErrorAction SilentlyContinue
        $last = @($p.LastUseTime, $(if ($hive) { $hive.LastWriteTime })) | Where-Object { $_ } | Sort-Object -Descending | Select-Object -First 1
        $stale = (-not $p.Loaded) -and $last -and ($last -lt $cutoff)

        $size = $null
        if ($stale -and -not $SkipSize) {
            $size = [math]::Round(((Get-ChildItem -LiteralPath $unc -Recurse -Force -File -ErrorAction SilentlyContinue |
                    Measure-Object Length -Sum).Sum) / 1GB, 2)
        }

        $action = if ($p.Loaded) { 'Skipped (loaded)' } elseif ($stale) { 'Stale' } else { 'In use' }
        if ($stale -and $Apply -and $PSCmdlet.ShouldProcess("$c : $($p.LocalPath)", 'Delete user profile')) {
            try { Remove-CimInstance -InputObject $p -ErrorAction Stop; $action = 'Deleted' }
            catch { $action = "Delete failed: $($_.Exception.Message)" }
        }
        [pscustomobject]@{ Computer = $c; User = $user; Path = $p.LocalPath; LastUsed = $last; SizeGB = $size; SID = $p.SID; Action = $action }
    }
    Remove-CimSession $s
}

$report | Sort-Object Action, LastUsed | Format-Table Computer, User, LastUsed, SizeGB, Action -AutoSize
$st = @($report | Where-Object Action -in 'Stale', 'Deleted')
Write-Host ("{0} stale profile(s), {1} GB." -f $st.Count, [math]::Round(($st | Measure-Object SizeGB -Sum).Sum, 2))
if (-not $Apply -and $st) { Write-Host "Nothing was deleted. Add -Apply (and first -WhatIf) to remove them." }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
