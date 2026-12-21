<#
.SYNOPSIS
    Finds duplicate files under a folder by size first, then SHA256, and shows how much space the copies waste.

.DESCRIPTION
    Read-only. Hashing every file is slow, so the script works in two passes:
    1. group files by size: a file with a unique size cannot have a duplicate, and is skipped
    2. hash only the files that share a size, with SHA256
    Each set of identical files gets a group number. "Wasted" is the space used by every copy
    except one. Nothing is deleted: review the CSV, then decide which copy to keep.
    -MinSizeKB skips small files (icons, config files) that are not worth the time.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7 (any OS).

.EXAMPLE
    .\Find-ClxDuplicateFiles.ps1 -Path \\CLX-FS01\Data -MinSizeKB 1024

.EXAMPLE
    .\Find-ClxDuplicateFiles.ps1 -Path D:\Photos -Include *.jpg, *.png

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Path,
    [string[]] $Include   = @('*'),
    [int]      $MinSizeKB = 100,
    [string]   $OutFile   = "$env:TEMP\clx-duplicate-files.csv"
)

$min = [int64]$MinSizeKB * 1KB
Write-Host "Listing files under $Path ..."
$candidates = Get-ChildItem -Path $Path -Recurse -File -Force -Include $Include -ErrorAction SilentlyContinue |
    Where-Object Length -ge $min | Group-Object Length | Where-Object Count -gt 1 | ForEach-Object Group

Write-Host "Hashing $(@($candidates).Count) file(s) that share a size with another file ..."
$i = 0
$hashed = foreach ($f in $candidates) {
    $i++; if ($i % 200 -eq 0) { Write-Progress -Activity 'Hashing' -Status $f.FullName -PercentComplete (100 * $i / $candidates.Count) }
    try { [pscustomobject]@{ File = $f; Hash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256 -ErrorAction Stop).Hash } } catch {}
}
Write-Progress -Activity 'Hashing' -Completed

$group = 0
$report = $hashed | Group-Object Hash | Where-Object Count -gt 1 | Sort-Object { $_.Group[0].File.Length * ($_.Count - 1) } -Descending | ForEach-Object {
    $group++
    foreach ($h in $_.Group) {
        [pscustomobject]@{
            Group     = $group
            Copies    = $_.Count
            SizeMB    = [math]::Round($h.File.Length / 1MB, 2)
            LastWrite = $h.File.LastWriteTime
            Path      = $h.File.FullName
            Hash      = $h.Hash
        }
    }
}

if (-not $report) { Write-Host 'No duplicate found.' -ForegroundColor Green; return }
$sets   = $report | Group-Object Group
$wasted = ($sets | ForEach-Object { $_.Group[0].SizeMB * ($_.Count - 1) } | Measure-Object -Sum).Sum
$report | Select-Object -First 60 | Format-Table Group, Copies, SizeMB, LastWrite, Path -AutoSize
Write-Host ("{0} set(s) of duplicates, about {1:N0} MB wasted." -f $sets.Count, $wasted)
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
