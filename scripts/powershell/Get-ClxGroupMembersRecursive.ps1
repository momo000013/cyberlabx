<#
.SYNOPSIS
    Lists every member of a group, nested groups included, and shows the path through which each one is a member.

.DESCRIPTION
    Read-only. Get-ADGroupMember -Recursive gives the final users but hides how they got there.
    For an access review you need the path: "j.doe is in Domain Admins because of
    GRP-CLX-Admins > GRP-CLX-Helpdesk". This script walks the nesting itself, keeps the path,
    stops on loops (group A in B in A), and also lists members from other domains
    (foreign security principals) instead of failing on them.

    Requirements:
    ActiveDirectory module (RSAT).

.EXAMPLE
    .\Get-ClxGroupMembersRecursive.ps1 -Group "Domain Admins"

.EXAMPLE
    .\Get-ClxGroupMembersRecursive.ps1 -Group GRP-CLX-Admins -OutFile C:\Reports\admins.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Group,
    [string] $OutFile = "$env:TEMP\clx-group-members-recursive.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

$rows = New-Object System.Collections.Generic.List[object]

function Expand-Group($dn, [string[]] $path, $seen) {
    if ($seen.Contains($dn)) {
        $rows.Add([pscustomobject]@{ Member = '(loop)'; Class = 'group'; Enabled = $null; Depth = $path.Count; Path = ($path -join ' > ') + ' > ' + $dn })
        return
    }
    [void]$seen.Add($dn)
    $g = Get-ADGroup $dn -Properties member
    foreach ($m in $g.member) {
        $o = Get-ADObject $m -Properties sAMAccountName, objectClass, userAccountControl
        $name = if ($o.sAMAccountName) { $o.sAMAccountName } else { $o.Name }
        $here = $path + $g.Name
        if ($o.ObjectClass -eq 'group') {
            $rows.Add([pscustomobject]@{ Member = $name; Class = 'group'; Enabled = $null; Depth = $here.Count; Path = $here -join ' > ' })
            Expand-Group $o.DistinguishedName $here $seen
        } else {
            $enabled = if ($o.userAccountControl) { -not ([int]$o.userAccountControl -band 2) } else { $null }
            $rows.Add([pscustomobject]@{ Member = $name; Class = $o.ObjectClass; Enabled = $enabled; Depth = $here.Count; Path = $here -join ' > ' })
        }
    }
    [void]$seen.Remove($dn)   # allow the same group again on another branch, block only real loops
}

$root = Get-ADGroup $Group
Expand-Group $root.DistinguishedName @() (New-Object System.Collections.Generic.HashSet[string])

$users = $rows | Where-Object Class -ne 'group'
Write-Host "$($root.Name): $(@($users | Select-Object -Unique Member).Count) unique non-group member(s), $(@($rows | Where-Object Class -eq 'group').Count) nested group link(s)."
$rows | Sort-Object Depth, Path, Member | Format-Table Member, Class, Enabled, Path -AutoSize -Wrap
$rows | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
