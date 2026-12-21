<#
.SYNOPSIS
    Lists SMB shares with their share permissions, flags shares open to Everyone or all users, and shows open sessions and files.

.DESCRIPTION
    Read-only. For each server:
    - every share that is not an admin share (C$, ADMIN$, IPC$ are left out unless -IncludeAdmin)
    - share-level permissions (Get-SmbShareAccess). A finding is raised when Everyone,
      Authenticated Users, Domain Users or Users have Change or Full on a share.
      Remember that the effective right is the most restrictive of share and NTFS permissions:
      check NTFS too with Get-Acl before you conclude.
    - encryption required, access-based enumeration, and the folder
    - with -Sessions: who is connected right now and how many files each one has open
      (useful before a maintenance reboot)

    Requirements:
    Windows 8 / Server 2012 or later (SmbShare module). Run as administrator.
    Remote targets: WinRM (CIM session).

.EXAMPLE
    .\Get-ClxSmbShareAudit.ps1 -ComputerName CLX-FS01

.EXAMPLE
    .\Get-ClxSmbShareAudit.ps1 -ComputerName CLX-FS01 -Sessions

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [switch]   $IncludeAdmin,
    [switch]   $Sessions,
    [string]   $OutFile      = "$env:TEMP\clx-smb-shares.csv"
)

$broad = 'Everyone', 'NT AUTHORITY\Authenticated Users', 'BUILTIN\Users', '*\Domain Users'

$report = foreach ($c in $ComputerName) {
    try { $s = New-CimSession -ComputerName $c -ErrorAction Stop } catch { Write-Warning "$c : $($_.Exception.Message)"; continue }
    $shares = Get-SmbShare -CimSession $s
    if (-not $IncludeAdmin) { $shares = $shares | Where-Object { -not $_.Special -and $_.Name -notmatch '\$$' } }

    foreach ($sh in $shares) {
        $acl = Get-SmbShareAccess -CimSession $s -Name $sh.Name -ErrorAction SilentlyContinue
        $open = $acl | Where-Object {
            $a = $_.AccountName
            $_.AccessControlType -eq 'Allow' -and $_.AccessRight -in 'Full', 'Change' -and ($broad | Where-Object { $a -like $_ })
        }
        [pscustomobject]@{
            Computer         = $c
            Share            = $sh.Name
            Path             = $sh.Path
            Permissions      = ($acl | ForEach-Object { "$($_.AccountName):$($_.AccessControlType)-$($_.AccessRight)" }) -join '; '
            OpenToEveryone   = [bool]$open
            EncryptData      = $sh.EncryptData
            AccessBasedEnum  = ($sh.FolderEnumerationMode -eq 'AccessBased')
            Description      = $sh.Description
        }
    }

    if ($Sessions) {
        Write-Host "`n== $c open sessions" -ForegroundColor Cyan
        $files = Get-SmbOpenFile -CimSession $s -ErrorAction SilentlyContinue
        Get-SmbSession -CimSession $s | ForEach-Object {
            $sid = $_.SessionId
            [pscustomobject]@{
                Client    = $_.ClientComputerName
                User      = $_.ClientUserName
                Dialect   = $_.Dialect
                OpenFiles = @($files | Where-Object SessionId -eq $sid).Count
                Seconds   = $_.SecondsExists
            }
        } | Sort-Object OpenFiles -Descending | Format-Table -AutoSize
    }
    Remove-CimSession $s
}

$report | Format-Table Computer, Share, Path, OpenToEveryone, EncryptData, AccessBasedEnum -AutoSize
$n = @($report | Where-Object OpenToEveryone).Count
if ($n) { Write-Host "$n share(s) give Change or Full to a broad group at share level." -ForegroundColor Yellow }
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
