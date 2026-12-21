<#
.SYNOPSIS
    Takes a quick baseline of a Windows server: installed roles and features, enabled local accounts, non-default shares, listening ports and custom scheduled tasks.

.DESCRIPTION
    Read-only. Run it before a migration, before handing a server over, or to keep a "known good"
    snapshot you can compare with later (Compare-ClxFolders on two runs). One text report per
    server with:
    - Windows roles and features installed (Get-WindowsFeature, servers only)
    - enabled local accounts with password last set and last logon (Get-LocalUser)
    - members of the local Administrators group
    - shares other than the default admin shares
    - listening TCP ports with the owning process
    - scheduled tasks outside \Microsoft\, with run-as account and last result
    Reports are written to -OutFolder as <server>-baseline-<date>.txt.

    Requirements:
    Windows Server 2016 or later for every section. Run as administrator.
    Remote targets: WinRM (Invoke-Command).

.EXAMPLE
    .\Get-ClxServerBaseline.ps1 -ComputerName CLX-DC01, CLX-EX01 -OutFolder C:\Reports\Baseline

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [string]   $OutFolder    = "$env:TEMP\clx-baseline"
)

$collect = {
    $out = New-Object System.Collections.Generic.List[string]
    function Add-Section($title, $data) {
        $out.Add("`n===== $title =====")
        $out.Add(($data | Format-Table -AutoSize | Out-String -Width 4096).TrimEnd())
    }
    $os = Get-CimInstance Win32_OperatingSystem
    $out.Add("Server  : $env:COMPUTERNAME")
    $out.Add("OS      : $($os.Caption) $($os.Version)")
    $out.Add("Booted  : $($os.LastBootUpTime)")
    $out.Add("Taken   : $(Get-Date -Format 'yyyy-MM-dd HH:mm')")

    if (Get-Command Get-WindowsFeature -ErrorAction SilentlyContinue) {
        Add-Section 'Roles and features' (Get-WindowsFeature | Where-Object Installed | Select-Object Name, DisplayName, FeatureType)
    }
    Add-Section 'Enabled local accounts' (Get-LocalUser | Where-Object Enabled | Select-Object Name, PasswordLastSet, LastLogon, PasswordExpires, Description)
    Add-Section 'Local Administrators' (Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction SilentlyContinue | Select-Object Name, ObjectClass, PrincipalSource)
    Add-Section 'Shares' (Get-SmbShare | Where-Object { -not $_.Special } | Select-Object Name, Path, Description)
    $procs = @{}; Get-Process | ForEach-Object { $procs[$_.Id] = $_.ProcessName }
    Add-Section 'Listening TCP ports' (Get-NetTCPConnection -State Listen | Sort-Object LocalPort -Unique |
        Select-Object LocalAddress, LocalPort, @{ n = 'Process'; e = { $procs[[int]$_.OwningProcess] } })
    Add-Section 'Scheduled tasks (non-Microsoft)' (Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft\*' -and $_.State -ne 'Disabled' } | ForEach-Object {
        $i = $_ | Get-ScheduledTaskInfo -ErrorAction SilentlyContinue
        [pscustomobject]@{ Task = "$($_.TaskPath)$($_.TaskName)"; RunAs = $_.Principal.UserId; LastResult = ('0x{0:X}' -f $i.LastTaskResult)
                           Command = (($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' | ') } })
    $out -join "`n"
}

New-Item -ItemType Directory -Path $OutFolder -Force | Out-Null
foreach ($c in $ComputerName) {
    try {
        $text = if ($c -in $env:COMPUTERNAME, 'localhost', '.') { & $collect } else { Invoke-Command -ComputerName $c -ScriptBlock $collect -ErrorAction Stop }
        $file = Join-Path $OutFolder ("{0}-baseline-{1}.txt" -f $c, (Get-Date -Format 'yyyyMMdd-HHmm'))
        $text | Set-Content -LiteralPath $file -Encoding UTF8
        Write-Host "$c -> $file" -ForegroundColor Green
    } catch { Write-Warning "$c : $($_.Exception.Message)" }
}
