<#
.SYNOPSIS
    Compares two folders file by file with SHA256 hashes and lists what is missing, extra or different.

.DESCRIPTION
    Read-only. Use it after a robocopy or a migration ("did everything arrive?"), to compare a
    script folder between two servers, or to spot a file changed on one node of a cluster.
    - Missing   : in the reference folder, not in the target
    - Extra     : in the target, not in the reference
    - Different : same relative path, different hash
    - Same      : identical (hidden unless -IncludeSame)
    Size and date alone can lie (a copy may change the date); the hash does not.
    -ShowDiff prints the changed lines of different text files (Compare-Object).

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7. Read access to both folders (local path or UNC).

.EXAMPLE
    .\Compare-ClxFolders.ps1 -Reference D:\Scripts -Target \\CLX-EX01\D$\Scripts

.EXAMPLE
    .\Compare-ClxFolders.ps1 -Reference .\v1 -Target .\v2 -Filter *.ps1 -ShowDiff

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Reference,
    [Parameter(Mandatory)] [string] $Target,
    [string] $Filter = '*',
    [switch] $IncludeSame,
    [switch] $ShowDiff,
    [string] $OutFile = "$env:TEMP\clx-folder-compare.csv"
)

function Get-Index($root) {
    $root = (Resolve-Path -LiteralPath $root).ProviderPath.TrimEnd('\', '/')
    $h = @{}
    Get-ChildItem -LiteralPath $root -Recurse -File -Filter $Filter -Force -ErrorAction SilentlyContinue | ForEach-Object {
        $rel = $_.FullName.Substring($root.Length).TrimStart('\', '/')
        $h[$rel] = [pscustomobject]@{ Path = $_.FullName; Size = $_.Length; Hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
    }
    $h
}

Write-Host "Hashing $Reference ..."; $a = Get-Index $Reference
Write-Host "Hashing $Target ...";    $b = Get-Index $Target

$report = foreach ($k in ($a.Keys + $b.Keys | Sort-Object -Unique)) {
    $x = $a[$k]; $y = $b[$k]
    $state = if (-not $y) { 'Missing' } elseif (-not $x) { 'Extra' } elseif ($x.Hash -ne $y.Hash) { 'Different' } else { 'Same' }
    if ($state -eq 'Same' -and -not $IncludeSame) { continue }
    [pscustomobject]@{ State = $state; File = $k; RefSize = $x.Size; TargetSize = $y.Size; RefHash = $x.Hash; TargetHash = $y.Hash }
}

Write-Host ("Reference: {0} file(s)   Target: {1} file(s)" -f $a.Count, $b.Count)
if (-not $report) { Write-Host "Both folders are identical." -ForegroundColor Green; return }
$report | Group-Object State | ForEach-Object { Write-Host ("{0,-10} {1}" -f $_.Name, $_.Count) }
$report | Format-Table State, File, RefSize, TargetSize -AutoSize

if ($ShowDiff) {
    foreach ($d in $report | Where-Object State -eq 'Different') {
        Write-Host "`n--- $($d.File)  (<= reference only, => target only)" -ForegroundColor Cyan
        Compare-Object (Get-Content -LiteralPath $a[$d.File].Path) (Get-Content -LiteralPath $b[$d.File].Path) |
            ForEach-Object { "{0} {1}" -f $_.SideIndicator, $_.InputObject }
    }
}
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
