<#
.SYNOPSIS
    Lists Remote Desktop Services sessions per host and collection (active, disconnected, idle), plus the main collection settings.

.DESCRIPTION
    Read-only. Before a maintenance window you want to know who is still connected and where.
    Through the RD Connection Broker the script lists:
    - every session (user, host, collection, state, idle time, logon time)
    - sessions disconnected or idle for more than -IdleHours, the usual clean-up candidates
    - with -Collections: per collection, the session limits (disconnected / idle / active
      time-outs), the user groups allowed, and the security layer and encryption level
    It changes nothing. To log users off, use Invoke-RDUserLogoff after you have checked the list.
    A host is put in drain mode with Set-RDSessionHost -NewConnectionAllowed No.

    Requirements:
    RemoteDesktop module (on the broker or with RSAT), rights on the RDS deployment.

.EXAMPLE
    .\Get-ClxRdsSessions.ps1 -ConnectionBroker CLX-RDCB01.cyberlabx.lab

.EXAMPLE
    .\Get-ClxRdsSessions.ps1 -ConnectionBroker CLX-RDCB01.cyberlabx.lab -Collections -IdleHours 8

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $ConnectionBroker,
    [int]    $IdleHours = 24,
    [switch] $Collections,
    [string] $OutFile   = "$env:TEMP\clx-rds-sessions.csv"
)

Import-Module RemoteDesktop -ErrorAction Stop

# Ask the broker which one is active when several brokers run in high availability
try { $active = (Get-RDConnectionBrokerHighAvailability -ConnectionBroker $ConnectionBroker -ErrorAction Stop).ActiveManagementServer } catch { $active = $null }
if ($active) { Write-Host "Active broker: $active"; $ConnectionBroker = $active }

$report = Get-RDUserSession -ConnectionBroker $ConnectionBroker | ForEach-Object {
    $idle = [timespan]::FromMilliseconds([double]$_.IdleTime)
    [pscustomobject]@{
        User       = "$($_.DomainName)\$($_.UserName)"
        Host       = $_.HostServer
        Collection = $_.CollectionName
        State      = $_.SessionState -replace '^STATE_', ''
        SessionId  = $_.UnifiedSessionId
        IdleHours  = [math]::Round($idle.TotalHours, 1)
        Created    = $_.CreateTime
        Disconnect = $_.DisconnectTime
    }
}

if (-not $report) { Write-Host 'No user session.' }
else {
    $report | Group-Object Host | Sort-Object Name | ForEach-Object {
        $a = @($_.Group | Where-Object State -eq 'ACTIVE').Count
        Write-Host ("{0,-35} {1,3} session(s), {2} active" -f $_.Name, $_.Count, $a)
    }
    $report | Sort-Object Host, User | Format-Table User, Host, Collection, State, IdleHours, Created -AutoSize
    $old = $report | Where-Object { $_.State -eq 'DISCONNECTED' -or $_.IdleHours -ge $IdleHours }
    if ($old) { Write-Host "$(@($old).Count) session(s) disconnected or idle for $IdleHours h or more." -ForegroundColor Yellow }
    $report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
    Write-Host "Report: $OutFile"
}

if ($Collections) {
    foreach ($c in Get-RDSessionCollection -ConnectionBroker $ConnectionBroker) {
        $n = $c.CollectionName
        $con = Get-RDSessionCollectionConfiguration -ConnectionBroker $ConnectionBroker -CollectionName $n -Connection
        $grp = Get-RDSessionCollectionConfiguration -ConnectionBroker $ConnectionBroker -CollectionName $n -UserGroup
        $sec = Get-RDSessionCollectionConfiguration -ConnectionBroker $ConnectionBroker -CollectionName $n -Security
        Write-Host "`n== Collection $n" -ForegroundColor Cyan
        [pscustomobject]@{
            DisconnectedLimitMin = $con.DisconnectedSessionLimitMin
            IdleLimitMin         = $con.IdleSessionLimitMin
            ActiveLimitMin       = $con.ActiveSessionLimitMin
            EndOnLimit           = $con.BrokenConnectionAction
            UserGroups           = ($grp.UserGroup -join ', ')
            SecurityLayer        = $sec.SecurityLayer
            EncryptionLevel      = $sec.EncryptionLevel
            NLA                  = $sec.AuthenticateUsingNLA
        } | Format-List
    }
}
