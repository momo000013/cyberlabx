<#
.SYNOPSIS
    Lists installed software from the registry (64-bit, 32-bit and per-user), with version, publisher and install date, on one or many computers.

.DESCRIPTION
    Read-only. It reads the Uninstall keys, the same source as "Apps & features":
      HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall
      HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall
      HKU\<each loaded user>\Software\Microsoft\Windows\CurrentVersion\Uninstall
    It does NOT use Win32_Product. Querying Win32_Product makes Windows Installer run a
    consistency check on every MSI package, which is slow and can trigger repairs.
    Use -Name to search for one product (wildcards allowed), e.g. to find old Java or 7-Zip.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. Remote targets: WinRM (Invoke-Command).

.EXAMPLE
    .\Get-ClxSoftwareInventory.ps1

.EXAMPLE
    .\Get-ClxSoftwareInventory.ps1 -ComputerName CLX-EX01, CLX-SQL01 -Name "*Java*"

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [string]   $Name         = '*',
    [switch]   $IncludeUpdates,
    [string]   $OutFile      = "$env:TEMP\clx-software-inventory.csv"
)

$collect = {
    param($Name, $IncludeUpdates)
    $roots = @(
        @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*';             Scope = 'Machine x64' }
        @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'; Scope = 'Machine x86' }
    )
    # Per-user installs, for users whose hive is loaded (logged on or service profiles)
    Get-ChildItem Registry::HKEY_USERS -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -match '^S-1-5-21-[\d-]+$' } | ForEach-Object {
            $roots += @{ Path = "Registry::HKEY_USERS\$($_.PSChildName)\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"; Scope = "User $($_.PSChildName)" }
        }
    foreach ($r in $roots) {
        Get-ItemProperty $r.Path -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName -and $_.DisplayName -like $Name } |
            Where-Object { $IncludeUpdates -or (-not $_.SystemComponent -and -not $_.ParentKeyName -and $_.ReleaseType -notmatch 'Update|Hotfix') } |
            ForEach-Object {
                $date = $null
                if ($_.InstallDate -match '^\d{8}$') { $date = [datetime]::ParseExact($_.InstallDate, 'yyyyMMdd', $null) }
                [pscustomobject]@{
                    Computer    = $env:COMPUTERNAME
                    Name        = $_.DisplayName
                    Version     = $_.DisplayVersion
                    Publisher   = $_.Publisher
                    InstallDate = $date
                    Scope       = $r.Scope
                    Uninstall   = $_.UninstallString
                }
            }
    }
}

$report = foreach ($c in $ComputerName) {
    try {
        if ($c -in $env:COMPUTERNAME, 'localhost', '.') { & $collect $Name $IncludeUpdates }
        else { Invoke-Command -ComputerName $c -ScriptBlock $collect -ArgumentList $Name, $IncludeUpdates -ErrorAction Stop |
               Select-Object * -ExcludeProperty PSComputerName, RunspaceId, PSShowComputerName }
    } catch {
        [pscustomobject]@{ Computer = $c; Name = 'ERROR'; Version = $_.Exception.Message }
    }
}

$report = $report | Sort-Object Computer, Name, Version -Unique
$report | Format-Table Computer, Name, Version, Publisher, InstallDate -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$(@($report).Count) entr(y/ies). Report: $OutFile"
