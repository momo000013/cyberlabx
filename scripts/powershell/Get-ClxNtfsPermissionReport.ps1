<#
.SYNOPSIS
    Exports NTFS permissions of a folder tree, keeps only what differs from the parent (explicit entries and broken inheritance), and flags broad write access.

.DESCRIPTION
    Read-only. A full ACL dump of a file server is millions of lines nobody reads. What an audit
    needs is where permissions change:
    - folders where inheritance is disabled
    - explicit (non-inherited) access entries, with the account, the rights and the scope
    - entries giving Modify, Write or FullControl to Everyone, Authenticated Users, Users or Domain Users
    - unresolved SIDs (S-1-5-21-...), left over from deleted accounts
    -Depth limits how deep it goes (folders only; files usually inherit). -IncludeInherited
    dumps every entry if you really need the full list.
    Share permissions are a second layer: see Get-ClxSmbShareAudit.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7 on Windows. Read permissions on the folders
    (run as an account with the "Back up files and directories" right to read everything).

.EXAMPLE
    .\Get-ClxNtfsPermissionReport.ps1 -Path \\CLX-FS01\Data -Depth 3

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Path,
    [ValidateRange(1, 50)] [int] $Depth = 3,
    [switch] $IncludeInherited,
    [string] $OutFile = "$env:TEMP\clx-ntfs-permissions.csv"
)

$broad = 'Everyone', 'NT AUTHORITY\Authenticated Users', 'BUILTIN\Users', '*\Domain Users'
$write = 'FullControl|Modify|Write|ChangePermissions|TakeOwnership'

$folders = @(Get-Item -LiteralPath $Path) + @(Get-ChildItem -LiteralPath $Path -Directory -Recurse -Depth ($Depth - 1) -Force -ErrorAction SilentlyContinue)
$denied = 0

$report = foreach ($f in $folders) {
    try { $acl = Get-Acl -LiteralPath $f.FullName -ErrorAction Stop } catch { $denied++; continue }
    $broken = $acl.AreAccessRulesProtected
    foreach ($a in $acl.Access) {
        if ($a.IsInherited -and -not $IncludeInherited -and -not $broken) { continue }
        $id = "$($a.IdentityReference)"
        $flags = @()
        if ($broken) { $flags += 'Inheritance disabled' }
        if ($a.AccessControlType -eq 'Allow' -and "$($a.FileSystemRights)" -match $write -and ($broad | Where-Object { $id -like $_ })) { $flags += 'Broad write access' }
        if ($id -match '^S-1-5-21-') { $flags += 'Unresolved SID' }
        [pscustomobject]@{
            Folder     = $f.FullName
            Owner      = $acl.Owner
            Identity   = $id
            Type       = $a.AccessControlType
            Rights     = $a.FileSystemRights
            Inherited  = $a.IsInherited
            AppliesTo  = "$($a.InheritanceFlags) / $($a.PropagationFlags)"
            Flags      = $flags -join '; '
        }
    }
}

Write-Host "$($folders.Count) folder(s) read, $denied could not be read."
$report | Where-Object Flags | Format-Table Folder, Identity, Rights, Flags -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$(@($report).Count) entr(y/ies). Report: $OutFile"
