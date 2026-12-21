<#
.SYNOPSIS
    Lists enabled computers (servers by default) that are in none of the given AD groups, for example servers missing from every patching or backup group.

.DESCRIPTION
    Read-only. When patching rings, backup tiers or GPO targeting rely on group membership, a
    new server that nobody added to a group is silently forgotten. Give the groups that should
    cover every server; the script returns the computers that are in none of them.
    - Nested membership counts (a computer in a group that is inside one of the groups is covered).
    - -ServersOnly (default) keeps computers whose operatingSystem contains "Server".
    - Disabled computer accounts and computers that have not logged on for -InactiveDays are left out.

    Requirements:
    ActiveDirectory module (RSAT).

.EXAMPLE
    .\Find-ClxComputersNotInGroups.ps1 -Group GRP-CLX-Patch-Ring1, GRP-CLX-Patch-Ring2, GRP-CLX-Patch-Manual

.EXAMPLE
    .\Find-ClxComputersNotInGroups.ps1 -Group GRP-CLX-Backup-Gold, GRP-CLX-Backup-Silver -ServersOnly:$false

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string[]] $Group,
    [switch] $ServersOnly = $true,
    [int]    $InactiveDays = 60,
    [string] $SearchBase,
    [string] $OutFile = "$env:TEMP\clx-computers-not-in-groups.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

$covered = New-Object System.Collections.Generic.HashSet[string]
foreach ($g in $Group) {
    try {
        Get-ADGroupMember -Identity $g -Recursive -ErrorAction Stop | Where-Object objectClass -eq 'computer' |
            ForEach-Object { [void]$covered.Add($_.DistinguishedName) }
    } catch { Write-Warning "Group $g : $($_.Exception.Message)" }
}

$since = (Get-Date).AddDays(-$InactiveDays)
$p = @{ Filter = 'Enabled -eq $true'; Properties = 'OperatingSystem', 'LastLogonDate', 'Description', 'whenCreated' }
if ($SearchBase) { $p.SearchBase = $SearchBase }

$report = Get-ADComputer @p | Where-Object {
    (-not $ServersOnly -or $_.OperatingSystem -like '*Server*') -and
    ($_.LastLogonDate -and $_.LastLogonDate -ge $since) -and
    -not $covered.Contains($_.DistinguishedName)
} | ForEach-Object {
    [pscustomobject]@{
        Name        = $_.Name
        OS          = $_.OperatingSystem
        LastLogon   = $_.LastLogonDate
        Created     = $_.whenCreated
        Description = $_.Description
        OU          = ($_.DistinguishedName -replace '^CN=[^,]+,', '')
    }
}

Write-Host "$($covered.Count) computer(s) covered by the groups."
if (-not $report) { Write-Host 'Every active computer is in at least one group.' -ForegroundColor Green; return }
$report | Sort-Object OU, Name | Format-Table -AutoSize
Write-Host "$(@($report).Count) computer(s) in none of the groups." -ForegroundColor Yellow
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
