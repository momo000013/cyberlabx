<#
.SYNOPSIS
    Audits the system PATH: finds folders that standard users can write to, and folders that no longer exist.

.DESCRIPTION
    Read-only. A program that starts another one without a full path can end up searching the PATH.
    If a standard user can write to one of these folders, that user can plant a program or a DLL
    that a privileged process may load.

    For each folder of the system PATH (HKLM), the script reports:
    - HIGH: writable by a broad group and listed before a Windows folder, so it is searched first
    - MEDIUM: writable by a broad group but listed after the Windows folders
    - CHECK: the folder is missing, or its permissions could not be read
    - OK: no write access found for Everyone, Authenticated Users, Users, Interactive or Domain Users

    Limits: deny entries, folder owners and other custom groups are not evaluated.

    Requirements:
    Windows PowerShell 5.1. Run as administrator. Remote targets: WinRM enabled and admin rights on them.

.EXAMPLE
    .\Get-ClxPathAudit.ps1

.EXAMPLE
    .\Get-ClxPathAudit.ps1 -ComputerName CLX-SRV01, CLX-SRV02 -OutFile C:\Temp\path-audit.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
    Idea based on research by Clément Labro on the SCRT blog (20 May 2025):
    https://blog.scrt.ch/2025/05/20/hijacking-the-windows-marebackup-scheduled-task-for-privilege-escalation/
    The script itself is an original CyberLabX script.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [string]   $OutFile      = "$env:TEMP\clx-path-audit.csv"
)

$scriptBlock = {
    # Well-known SIDs, so the check works on any Windows language
    $broad = 'S-1-1-0', 'S-1-5-11', 'S-1-5-32-545', 'S-1-5-4'
    # Create files, change permissions, take ownership, generic write, generic all
    $writeMask = 0x2 -bor 0x40000 -bor 0x80000 -bor 0x40000000 -bor 0x10000000

    $winDir = if ($env:SystemRoot) { $env:SystemRoot } else { 'C:\Windows' }
    $raw    = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -Name Path).Path
    $dirs   = @($raw -split ';' | ForEach-Object { [Environment]::ExpandEnvironmentVariables($_.Trim().Trim('"')) } | Where-Object { $_ })

    # Position of the last Windows folder: anything writable before it is searched first
    $lastWin = -1
    for ($i = 0; $i -lt $dirs.Count; $i++) {
        if ($dirs[$i].TrimEnd('\') -eq $winDir -or $dirs[$i] -like "$winDir\*") { $lastWin = $i }
    }

    for ($i = 0; $i -lt $dirs.Count; $i++) {
        $dir = $dirs[$i]; $level = 'OK'; $who = @(); $detail = ''
        if (-not (Test-Path -LiteralPath $dir)) {
            $level = 'CHECK'; $detail = 'Folder missing: remove the entry, or check who can create it'
        } else {
            try {
                foreach ($ace in (Get-Acl -LiteralPath $dir -ErrorAction Stop).Access) {
                    if ("$($ace.AccessControlType)" -ne 'Allow') { continue }
                    if ("$($ace.PropagationFlags)" -match 'InheritOnly') { continue }   # applies to children only
                    if (-not ([int64]$ace.FileSystemRights -band $writeMask)) { continue }
                    $sid = try { $ace.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { "$($ace.IdentityReference)" }
                    if ($sid -in $broad -or $sid -match '^S-1-5-21-.+-513$') { $who += "$($ace.IdentityReference)" }
                }
                if ($who) {
                    $level  = if ($i -lt $lastWin) { 'HIGH' } else { 'MEDIUM' }
                    $detail = 'Standard users can create files here'
                }
            } catch { $level = 'CHECK'; $detail = "Permissions not read: $($_.Exception.Message)" }
        }
        [pscustomobject]@{
            Computer = $env:COMPUTERNAME; Position = $i + 1; Folder = $dir; Level = $level
            WritableBy = ($who | Select-Object -Unique) -join '; '; Detail = $detail
        }
    }
}

$report = foreach ($c in $ComputerName) {
    try {
        # The local computer is read directly, so WinRM is not needed for it
        $rows = if ($c -in $env:COMPUTERNAME, 'localhost', '.') { & $scriptBlock }
                else { Invoke-Command -ComputerName $c -ScriptBlock $scriptBlock -ErrorAction Stop }
        $rows | Select-Object @{n='Computer';e={$c}}, Position, Folder, Level, WritableBy, Detail
    } catch { Write-Warning "$c : $($_.Exception.Message)" }
}

$report | Format-Table Computer, Position, Level, Folder, WritableBy -AutoSize
$n = @($report | Where-Object Level -in 'HIGH', 'MEDIUM').Count
if ($n) { Write-Host "$n PATH folder(s) writable by standard users: fix the permissions or remove the entry." -ForegroundColor Yellow }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
