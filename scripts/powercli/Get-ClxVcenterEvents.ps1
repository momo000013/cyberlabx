<#
.SYNOPSIS
    Pulls vCenter events for the last N hours and keeps the ones that matter: HA restarts, host disconnections, VM power changes, deletions, permission and alarm changes.

.DESCRIPTION
    Read-only. "What happened to this VM last night?" The script reads events with Get-VIEvent
    and classifies them by type. By default it keeps:
    - HA / host problems: host disconnected or not responding, HA restarted VMs, host entered maintenance
    - VM changes: powered off / on, reset, removed, reconfigured, migrated (vMotion, DRS)
    - security-relevant: permission added / removed / changed, role changes, user logins
    - errors and warnings from any source
    Use -Entity to limit to one VM or host, -Text to search the message, -All to keep everything.

    Requirements:
    VMware PowerCLI. Read-only role on vCenter.

.EXAMPLE
    .\Get-ClxVcenterEvents.ps1 -Hours 12

.EXAMPLE
    .\Get-ClxVcenterEvents.ps1 -Entity CLX-SQL01 -Hours 72

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [int]    $Hours      = 24,
    [string] $Entity,
    [string] $Text,
    [switch] $All,
    [int]    $MaxSamples = 100000,
    [string] $OutFile    = "$env:TEMP\clx-vcenter-events.csv"
)

if (-not $global:DefaultVIServers) { throw 'Not connected. Run Connect-VIServer first.' }

$categories = [ordered]@{
    'Host/HA'  = 'HostConnectionLostEvent|HostNotResponding|HostDisconnectedEvent|HostShutdownEvent|EnteredMaintenanceModeEvent|ExitMaintenanceModeEvent|DasHostFailedEvent|VmRestartedOnAlternateHostEvent|DasVmPowerOnFailedEvent|HostCnxFailed'
    'VM power' = 'VmPoweredOffEvent|VmPoweredOnEvent|VmResettingEvent|VmGuestShutdownEvent|VmGuestRebootEvent|VmSuspendedEvent'
    'VM change'= 'VmRemovedEvent|VmReconfiguredEvent|VmCreatedEvent|VmClonedEvent|VmRenamedEvent|VmMigratedEvent|DrsVmMigratedEvent|VmRelocatedEvent'
    'Security' = 'PermissionAddedEvent|PermissionRemovedEvent|PermissionUpdatedEvent|RoleAddedEvent|RoleRemovedEvent|RoleUpdatedEvent|UserLoginSessionEvent|BadUsernameSessionEvent'
}

$p = @{ Start = (Get-Date).AddHours(-$Hours); MaxSamples = $MaxSamples }
if ($Entity) { $p.Entity = Get-Inventory -Name $Entity -ErrorAction Stop }
$events = Get-VIEvent @p

$report = foreach ($e in $events) {
    $type = $e.GetType().Name
    if ($type -eq 'EventEx' -or $type -eq 'ExtendedEvent') { $type = $e.EventTypeId }
    $cat = ($categories.Keys | Where-Object { $type -match $categories[$_] } | Select-Object -First 1)
    $sev = if ($e.PSObject.Properties['Severity']) { "$($e.Severity)" } else { '' }
    if (-not $cat -and $sev -in 'error', 'warning') { $cat = "Other $sev" }
    if (-not $cat -and -not $All) { continue }
    if ($Text -and $e.FullFormattedMessage -notlike "*$Text*") { continue }
    [pscustomobject]@{
        Time     = $e.CreatedTime
        Category = if ($cat) { $cat } else { 'Other' }
        Type     = $type
        User     = $e.UserName
        VM       = $e.Vm.Name
        Host     = $e.Host.Name
        Message  = $e.FullFormattedMessage
    }
}

if (-not $report) { Write-Host 'No matching event.'; return }
$report | Group-Object Category | Sort-Object Name | ForEach-Object { Write-Host ("{0,-15} {1}" -f $_.Name, $_.Count) }
$report | Sort-Object Time -Descending | Select-Object -First 60 | Format-Table Time, Category, VM, Host, User, Message -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report: $OutFile"
