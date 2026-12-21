<#
.SYNOPSIS
    Lists TCP connections and listening ports with the process, its path and its owner, and groups outbound traffic by remote address.

.DESCRIPTION
    Read-only. netstat -ano gives a PID; this gives the answer you actually need: which program,
    from which folder, run by which account, talks to which address.
    A process running from a user profile, a temp folder or ProgramData that talks to the
    internet deserves a closer look. Loopback connections are hidden unless -IncludeLoopback.

    Requirements:
    Windows 8 / Server 2012 or later (NetTCPIP module). Run as administrator to see the owner
    of processes from other accounts. Remote: run it through Invoke-Command.

.EXAMPLE
    .\Get-ClxNetConnections.ps1

.EXAMPLE
    .\Get-ClxNetConnections.ps1 -State Listen

.EXAMPLE
    Invoke-Command -ComputerName CLX-EX01 -FilePath .\Get-ClxNetConnections.ps1

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [ValidateSet('Established', 'Listen', 'All')]
    [string] $State = 'Established',
    [switch] $IncludeLoopback,
    [string] $OutFile = "$env:TEMP\clx-net-connections.csv"
)

# One CIM call for every process: path and owner
$procs = @{}
Get-CimInstance Win32_Process | ForEach-Object {
    $owner = $null
    try { $o = Invoke-CimMethod -InputObject $_ -MethodName GetOwner -ErrorAction Stop; if ($o.User) { $owner = "$($o.Domain)\$($o.User)" } } catch {}
    $procs[[int]$_.ProcessId] = [pscustomobject]@{ Name = $_.Name; Path = $_.ExecutablePath; Owner = $owner }
}

$conn = Get-NetTCPConnection -ErrorAction SilentlyContinue
if ($State -ne 'All') { $conn = $conn | Where-Object State -eq $State }
if (-not $IncludeLoopback) {
    $conn = $conn | Where-Object { $_.RemoteAddress -notin '127.0.0.1', '::1' -and $_.LocalAddress -notin '127.0.0.1', '::1' }
}

$report = $conn | ForEach-Object {
    $p = $procs[[int]$_.OwningProcess]
    [pscustomobject]@{
        State      = $_.State
        Local      = "$($_.LocalAddress):$($_.LocalPort)"
        Remote     = "$($_.RemoteAddress):$($_.RemotePort)"
        RemoteIP   = $_.RemoteAddress
        PID        = $_.OwningProcess
        Process    = $p.Name
        Owner      = $p.Owner
        Path       = $p.Path
        Suspicious = [bool]($p.Path -match '\\(AppData|Temp|ProgramData|Users\\Public)\\')
    }
}

$report | Sort-Object Process, Remote | Format-Table State, Local, Remote, PID, Process, Owner -AutoSize
$odd = $report | Where-Object Suspicious
if ($odd) {
    Write-Host "Processes running from user or temp folders:" -ForegroundColor Yellow
    $odd | Format-Table Process, Path, Remote -AutoSize
}
if ($State -ne 'Listen') {
    Write-Host "Top remote addresses:"
    $report | Where-Object { $_.RemoteIP -notin '0.0.0.0', '::' } | Group-Object RemoteIP | Sort-Object Count -Descending |
        Select-Object -First 15 Count, Name | Format-Table -AutoSize
}
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
