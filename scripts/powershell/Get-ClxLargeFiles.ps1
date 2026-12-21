<#
.SYNOPSIS
    Finds the biggest files on a disk or under a folder, with an optional filter on extension and age, and totals by extension.

.DESCRIPTION
    Read-only. When a volume fills up you want the answer in one pass: which files, where, how big,
    when last written. Access-denied folders are skipped quietly and counted.
    -Extension limits the search (for example .pst .iso .vhdx .bak .zip).
    -OlderThanDays keeps only files not written for that many days (good clean-up candidates).
    -Depth limits recursion. Without -Path, every fixed local disk is scanned.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. Run as administrator to read every folder.

.EXAMPLE
    .\Get-ClxLargeFiles.ps1 -Path D:\ -MinSizeMB 1024

.EXAMPLE
    .\Get-ClxLargeFiles.ps1 -Path \\CLX-FS01\Share -Extension .pst, .iso -OlderThanDays 365

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $Path,
    [int]      $MinSizeMB     = 500,
    [string[]] $Extension,
    [int]      $OlderThanDays,
    [int]      $Depth,
    [int]      $Top           = 100,
    [string]   $OutFile       = "$env:TEMP\clx-large-files.csv"
)

if (-not $Path) {
    $Path = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType = 3' | ForEach-Object { "$($_.DeviceID)\" }
}
$min    = [int64]$MinSizeMB * 1MB
$cutoff = if ($OlderThanDays) { (Get-Date).AddDays(-$OlderThanDays) } else { $null }
$ext    = $Extension | ForEach-Object { if ($_.StartsWith('.')) { $_.ToLower() } else { ".$($_.ToLower())" } }
$denied = 0

$files = foreach ($p in $Path) {
    $gci = @{ LiteralPath = $p; File = $true; Recurse = $true; Force = $true; ErrorAction = 'SilentlyContinue'; ErrorVariable = '+gciErr' }
    if ($PSBoundParameters.ContainsKey('Depth')) { $gci.Depth = $Depth }
    Get-ChildItem @gci | Where-Object {
        $_.Length -ge $min -and
        (-not $ext -or $_.Extension.ToLower() -in $ext) -and
        (-not $cutoff -or $_.LastWriteTime -lt $cutoff)
    }
}
$denied = @($gciErr).Count

$report = $files | Sort-Object Length -Descending | Select-Object -First $Top | ForEach-Object {
    [pscustomobject]@{
        SizeGB     = [math]::Round($_.Length / 1GB, 2)
        Extension  = $_.Extension
        LastWrite  = $_.LastWriteTime
        LastAccess = $_.LastAccessTime
        Path       = $_.FullName
    }
}

if (-not $report) { Write-Host "No file of $MinSizeMB MB or more matches." -ForegroundColor Green; return }
$report | Format-Table SizeGB, LastWrite, Path -AutoSize
Write-Host "By extension (all matches, not only the top $Top):"
$files | Group-Object Extension | ForEach-Object {
    [pscustomobject]@{ Extension = $_.Name; Files = $_.Count; TotalGB = [math]::Round(($_.Group | Measure-Object Length -Sum).Sum / 1GB, 2) }
} | Sort-Object TotalGB -Descending | Format-Table -AutoSize
if ($denied) { Write-Host "$denied folder(s) or file(s) could not be read (access denied or path too long)." -ForegroundColor Yellow }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
