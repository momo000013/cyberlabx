<#
.SYNOPSIS
    Tests a list of TCP ports on a list of hosts and exports the result to CSV.

.DESCRIPTION
    Read-only: the script only opens TCP connections, it changes nothing.
    For each host and port it records whether the TCP handshake succeeded.
    UDP cannot be tested this way (no handshake), see the TCP vs UDP page.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7+ on Windows (uses Test-NetConnection).
    No admin rights needed.

.EXAMPLE
    .\Test-ClxTcpPorts.ps1
    Uses the example hosts and ports below.

.EXAMPLE
    .\Test-ClxTcpPorts.ps1 -ComputerName CLX-DC01,CLX-EX01 -Port 53,389,443 -OutFile C:\Reports\ports.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>

[CmdletBinding()]
param(
    # ---- Adapt these values to your environment -------------------------
    [string[]] $ComputerName = @('CLX-DC01', 'CLX-EX01'),   # hosts to test
    [int[]]    $Port         = @(53, 88, 389, 443, 445),     # TCP ports to test
    [string]   $OutFile      = "$env:TEMP\clx-tcp-ports.csv" # CSV report path
    # ----------------------------------------------------------------------
)

# Collect one result line per host and port
$results = foreach ($computer in $ComputerName) {
    foreach ($p in $Port) {
        # -WarningAction SilentlyContinue hides the yellow warning on failed ports
        $test = Test-NetConnection -ComputerName $computer -Port $p -WarningAction SilentlyContinue

        [pscustomobject]@{
            Host      = $computer
            Port      = $p
            Open      = $test.TcpTestSucceeded          # True = handshake OK
            RemoteIP  = $test.RemoteAddress             # empty if the name did not resolve
            TestedAt  = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        }
    }
}

# Show the result on screen, closed ports first
$results | Sort-Object Open, Host, Port | Format-Table -AutoSize

# Save the full report
$results | Export-Csv -Path $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "Report saved to $OutFile"
