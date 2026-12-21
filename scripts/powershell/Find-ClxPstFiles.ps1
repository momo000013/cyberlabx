<#
.SYNOPSIS
    Finds Outlook PST files (and optionally OST files) on computers or file shares, with size, owner and last write, to plan an archive import or a clean-up.

.DESCRIPTION
    Read-only. PST files on network shares corrupt easily, are not in the mailbox backup and
    often hold old mail that should be imported into an archive mailbox. The script:
    - scans the given paths (local disks, C:\Users, or UNC shares) for *.pst, and *.ost with -IncludeOst
    - reports size, owner (from the ACL) and last write time
    - flags PST files on network paths, which Microsoft does not support for use over the network
    -OlderThanDays keeps only files not written for that long (likely no longer attached in Outlook).

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7 on Windows. Read access to the paths.

.EXAMPLE
    .\Find-ClxPstFiles.ps1 -Path \\CLX-FS01\Home$

.EXAMPLE
    .\Find-ClxPstFiles.ps1 -Path C:\Users -IncludeOst

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string[]] $Path,
    [switch] $IncludeOst,
    [int]    $OlderThanDays,
    [string] $OutFile = "$env:TEMP\clx-pst-files.csv"
)

$include = @('*.pst'); if ($IncludeOst) { $include += '*.ost' }
$cutoff  = if ($OlderThanDays) { (Get-Date).AddDays(-$OlderThanDays) } else { [datetime]::MaxValue }

$report = foreach ($p in $Path) {
    Get-ChildItem -Path $p -Recurse -File -Force -Include $include -ErrorAction SilentlyContinue |
        Where-Object LastWriteTime -lt $cutoff | ForEach-Object {
            $owner = try { (Get-Acl -LiteralPath $_.FullName -ErrorAction Stop).Owner } catch { $null }
            [pscustomobject]@{
                Type      = $_.Extension.TrimStart('.').ToUpper()
                SizeGB    = [math]::Round($_.Length / 1GB, 2)
                LastWrite = $_.LastWriteTime
                Owner     = $owner
                OnNetwork = $_.FullName.StartsWith('\\')
                Path      = $_.FullName
            }
        }
}

if (-not $report) { Write-Host 'No file found.' -ForegroundColor Green; return }
$report | Sort-Object SizeGB -Descending | Format-Table Type, SizeGB, LastWrite, Owner, Path -AutoSize
$report | Group-Object Type | ForEach-Object {
    Write-Host ("{0}: {1} file(s), {2:N1} GB" -f $_.Name, $_.Count, ($_.Group | Measure-Object SizeGB -Sum).Sum)
}
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
