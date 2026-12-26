<#
.SYNOPSIS
    Reports Hyper-V hosts and their VMs: host capacity, VM state, memory and CPU, virtual disks, old checkpoints and Hyper-V Replica health.

.DESCRIPTION
    Read-only. For every host it writes one row per check to a CSV report:
    - Host: logical processors, memory, and the virtual CPUs and memory assigned to running VMs.
      Memory assigned to running VMs above -MemoryWarningPercent of the host memory is WARN.
      More virtual CPUs than logical processors is normal in Hyper-V. It is shown as information, not as a fault.
    - VM: state, generation, configuration version, virtual CPUs, memory (dynamic memory or not) and uptime.
    - Checkpoints: number of checkpoints per VM and age of the oldest one. A checkpoint older than -CheckpointDays is WARN.
      An old checkpoint keeps a differencing disk (.avhdx) that grows and slows the VM.
    - Disks: type, current file size and maximum size of each virtual disk (Get-VHD).
    - Replica: replication state and health of VMs that use Hyper-V Replica. Warning is WARN, Critical is FAIL.
    Status values: OK, WARN, FAIL, CHECK (the check itself could not run, for example a host is unreachable).
    This report shows the state of the virtualisation layer. It is not a backup report.

    Requirements:
    Hyper-V PowerShell module (RSAT: Hyper-V Management Tools, or the Hyper-V role).
    Run in an elevated PowerShell, or as a member of the Hyper-V Administrators group, on the host or with rights on the remote hosts.

.PARAMETER ComputerName
    Hyper-V hosts to check. Default: the local computer.

.PARAMETER CheckpointDays
    Age in days from which a checkpoint is reported as WARN. Default 7.

.PARAMETER MemoryWarningPercent
    Share of the host memory assigned to running VMs from which a host is reported as WARN. Default 90.

.PARAMETER OutFile
    CSV report. Default: clx-hyperv-report.csv in the temp folder.

.EXAMPLE
    .\Get-ClxHyperVReport.ps1

.EXAMPLE
    .\Get-ClxHyperVReport.ps1 -ComputerName CLX-HV01, CLX-HV02 -CheckpointDays 3 -OutFile C:\Temp\hyperv.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string[]] $ComputerName = @($env:COMPUTERNAME),
    [int]      $CheckpointDays = 7,
    [int]      $MemoryWarningPercent = 90,
    [string]   $OutFile = "$env:TEMP\clx-hyperv-report.csv"
)

Import-Module Hyper-V -ErrorAction Stop

$rows = New-Object System.Collections.Generic.List[object]
function Add-Row($hostName, $vm, $check, $status, $detail) {
    $rows.Add([pscustomobject]@{
        Host = $hostName; VM = $vm; Check = $check; Status = $status; Detail = $detail
    })
}
function ToGB($bytes) { [math]::Round(([double]$bytes) / 1GB, 1) }

foreach ($h in $ComputerName) {
    try {
        $vmHost = Get-VMHost -ComputerName $h -ErrorAction Stop
        $vms = @(Get-VM -ComputerName $h -ErrorAction Stop)
    } catch {
        Add-Row $h '' 'Host' 'CHECK' "Cannot read the Hyper-V host: $($_.Exception.Message)"
        continue
    }

    # Host capacity against the running VMs
    $running = @($vms | Where-Object { "$($_.State)" -eq 'Running' })
    $vcpu = 0; $mem = [double]0
    foreach ($r in $running) { $vcpu += [int]$r.ProcessorCount; $mem += [double]$r.MemoryAssigned }
    $pct = 0
    if ($vmHost.MemoryCapacity) { $pct = [math]::Round(100 * $mem / [double]$vmHost.MemoryCapacity) }
    $status = 'OK'
    if ($pct -ge $MemoryWarningPercent) { $status = 'WARN' }
    Add-Row $h '' 'Host' $status ("$($vmHost.LogicalProcessorCount) logical processors, $(ToGB $vmHost.MemoryCapacity) GB memory; " +
        "$($running.Count) of $($vms.Count) VMs running with $vcpu virtual CPUs and $(ToGB $mem) GB assigned ($pct% of host memory)")

    foreach ($vm in ($vms | Sort-Object Name)) {
        $name = $vm.Name

        # State, configuration, memory
        $memMode = 'static memory'
        if ($vm.DynamicMemoryEnabled) { $memMode = 'dynamic memory' }
        $up = ''
        if ("$($vm.State)" -eq 'Running' -and $vm.Uptime) { $up = ", up $([int]([timespan]$vm.Uptime).TotalDays) day(s)" }
        Add-Row $h $name 'VM' 'OK' ("$($vm.State), generation $($vm.Generation), version $($vm.Version), " +
            "$($vm.ProcessorCount) vCPU, $(ToGB $vm.MemoryAssigned) GB assigned ($memMode)$up")

        # Checkpoints
        try {
            $snaps = @(Get-VMSnapshot -VM $vm -ErrorAction Stop)
            if ($snaps.Count -eq 0) {
                Add-Row $h $name 'Checkpoints' 'OK' 'No checkpoint'
            } else {
                $oldest = ($snaps | Where-Object { $_.CreationTime } | Sort-Object CreationTime | Select-Object -First 1).CreationTime
                if (-not $oldest) {
                    Add-Row $h $name 'Checkpoints' 'CHECK' "$($snaps.Count) checkpoint(s), creation time not available: age unknown"
                } else {
                    $age = [int]((Get-Date) - $oldest).TotalDays
                    $status = 'OK'
                    if ($age -ge $CheckpointDays) { $status = 'WARN' }
                    Add-Row $h $name 'Checkpoints' $status "$($snaps.Count) checkpoint(s), the oldest is $age day(s) old"
                }
            }
        } catch {
            Add-Row $h $name 'Checkpoints' 'CHECK' "Cannot read the checkpoints: $($_.Exception.Message)"
        }

        # Virtual disks
        try {
            foreach ($d in @(Get-VMHardDiskDrive -VM $vm -ErrorAction Stop)) {
                if (-not $d.Path) { Add-Row $h $name 'Disk' 'OK' 'Physical disk attached (no virtual disk file)'; continue }
                try {
                    $v = Get-VHD -Path $d.Path -ComputerName $h -ErrorAction Stop
                    Add-Row $h $name 'Disk' 'OK' "$($d.Path): $($v.VhdType), file $(ToGB $v.FileSize) GB, maximum $(ToGB $v.Size) GB"
                } catch {
                    Add-Row $h $name 'Disk' 'CHECK' "Cannot read $($d.Path): $($_.Exception.Message)"
                }
            }
        } catch {
            Add-Row $h $name 'Disk' 'CHECK' "Cannot read the disks: $($_.Exception.Message)"
        }

        # Hyper-V Replica (only VMs that replicate)
        try {
            $rep = Get-VMReplication -VMName $name -ComputerName $h -ErrorAction Stop
            if ($rep -and "$($rep.ReplicationState)" -ne 'NotApplicable') {
                $health = "$($rep.ReplicationHealth)"
                $status = 'OK'
                if ($health -eq 'Warning') { $status = 'WARN' }
                if ($health -eq 'Critical') { $status = 'FAIL' }
                Add-Row $h $name 'Replica' $status "Replication state $($rep.ReplicationState), health $health"
            }
        } catch {
            # A VM without replication can answer with an error: nothing to report
        }
    }
}

$rank = @{ FAIL = 0; CHECK = 1; WARN = 2; OK = 3 }
$report = $rows | Sort-Object @{ Expression = { $rank[$_.Status] } }, Host, VM, Check
$report | Where-Object Status -ne 'OK' | Format-Table Status, Host, VM, Check, Detail -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
$cnt = $report | Group-Object Status | ForEach-Object { "$($_.Name)=$($_.Count)" }
Write-Host ("Checks: " + ($cnt -join ', ') + ". Report: $OutFile")
