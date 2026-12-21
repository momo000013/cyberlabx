<#
.SYNOPSIS
    Turns a server inventory CSV into a folder tree of servers.txt files (per environment, per application) to feed other scripts.

.DESCRIPTION
    Creates files only under -OutFolder. Many scripts take -ComputerName (Get-Content servers.txt).
    Keeping one big list by hand gets messy; this builds the lists from one inventory export
    (CMDB, vCenter, AD, spreadsheet). Example result:

        servers\all.txt
        servers\PROD\servers.txt
        servers\PROD\ERP\servers.txt
        servers\TEST\servers.txt

    The column names are parameters, so it works with any export. Rows where -RetiredColumn is
    true/yes/1 are skipped. Names are trimmed, upper-cased and de-duplicated. The output folder
    is rebuilt on each run, so lists never keep servers that left the inventory.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7 (any OS).

.EXAMPLE
    .\Export-ClxServerLists.ps1 -Csv .\inventory.csv -OutFolder .\servers

.EXAMPLE
    .\Export-ClxServerLists.ps1 -Csv .\cmdb.csv -Delimiter ';' -NameColumn Hostname -GroupBy Env, App

.EXAMPLE
    Invoke-Command -ComputerName (Get-Content .\servers\PROD\servers.txt) -ScriptBlock { hostname }

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $Csv,
    [string]   $OutFolder     = '.\servers',
    [string]   $Delimiter     = ',',
    [string]   $NameColumn    = 'Name',
    [string[]] $GroupBy       = @('Environment', 'Application'),
    [string]   $RetiredColumn = 'Retired'
)

$rows = Import-Csv -LiteralPath $Csv -Delimiter $Delimiter
if (-not $rows) { throw "$Csv is empty." }
foreach ($col in @($NameColumn) + $GroupBy) {
    if ($col -notin $rows[0].PSObject.Properties.Name) { throw "Column '$col' not found. Columns: $($rows[0].PSObject.Properties.Name -join ', ')" }
}

$rows = $rows | Where-Object {
    $_.$NameColumn -and -not ($rows[0].PSObject.Properties.Name -contains $RetiredColumn -and "$($_.$RetiredColumn)" -match '^(true|yes|1|y)$')
}

function Get-SafeName([string] $s) { $v = ($s -replace '[\\/:*?"<>|]', '_').Trim(); if ($v) { $v } else { 'unknown' } }

if (-not $PSCmdlet.ShouldProcess($OutFolder, 'Rebuild server lists')) { return }
if (Test-Path -LiteralPath $OutFolder) { Remove-Item -LiteralPath $OutFolder -Recurse -Force }
New-Item -ItemType Directory -Path $OutFolder | Out-Null

$lists = @{}
foreach ($r in $rows) {
    $name = $r.$NameColumn.Trim().ToUpper()
    $parts = @()
    $key = 'all.txt'
    if (-not $lists.ContainsKey($key)) { $lists[$key] = New-Object System.Collections.Generic.HashSet[string] }
    [void]$lists[$key].Add($name)
    foreach ($g in $GroupBy) {
        $parts += Get-SafeName $r.$g
        $key = (Join-Path ($parts -join [IO.Path]::DirectorySeparatorChar) 'servers.txt')
        if (-not $lists.ContainsKey($key)) { $lists[$key] = New-Object System.Collections.Generic.HashSet[string] }
        [void]$lists[$key].Add($name)
    }
}

foreach ($k in $lists.Keys | Sort-Object) {
    $file = Join-Path $OutFolder $k
    New-Item -ItemType Directory -Path (Split-Path $file) -Force | Out-Null
    $lists[$k] | Sort-Object | Set-Content -LiteralPath $file -Encoding ASCII
    Write-Host ("{0,5}  {1}" -f $lists[$k].Count, $k)
}
Write-Host "Lists written under $OutFolder"
