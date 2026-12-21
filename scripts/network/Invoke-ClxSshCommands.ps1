<#
.SYNOPSIS
    Runs a read-only set of show commands on network devices over SSH (Cisco IOS / IOS-XE, Brocade FOS) and saves each device's output to a text file.

.DESCRIPTION
    Read-only by design: the built-in command sets only contain show / display commands.
    Typical use: collect a state snapshot of every switch before and after a change, then
    compare the two folders with Compare-ClxFolders.
    - Credentials come from Get-Credential (or -Credential). No password in the script.
    - Host keys are checked: the session fails on an unknown or changed key (-ErrorOnUntrusted).
      Trust a device once, after checking its fingerprint on the console, with
      Get-SSHHostKey / New-SSHTrustedHost. Blindly accepting keys (-AcceptKey) would let a
      man-in-the-middle collect your admin password.
    - Many network OS do not support SSH "exec" channels well, so an interactive shell stream
      is used, with paging turned off first (terminal length 0 on Cisco).
    Command sets: CiscoHealth, CiscoInterfaces, BrocadeFC. Use -Command to give your own list.

    Requirements:
    PowerShell 7 recommended. Posh-SSH 3.x or later (Install-Module Posh-SSH -Scope CurrentUser).
    SSH reachable on the devices; a read-only (privilege 1 or 'user' role) account is enough.

.EXAMPLE
    .\Invoke-ClxSshCommands.ps1 -Device 10.10.0.2, 10.10.0.3 -CommandSet CiscoHealth

.EXAMPLE
    .\Invoke-ClxSshCommands.ps1 -Device (Get-Content .\fc-switches.txt) -CommandSet BrocadeFC -OutFolder C:\Reports\fc

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string[]] $Device,
    [ValidateSet('CiscoHealth', 'CiscoInterfaces', 'BrocadeFC')]
    [string]   $CommandSet = 'CiscoHealth',
    [string[]] $Command,
    [pscredential] $Credential = (Get-Credential -Message 'Read-only account for the devices'),
    [int]      $WaitSeconds = 3,
    [string]   $OutFolder = "$env:TEMP\clx-ssh-output"
)

Import-Module Posh-SSH -ErrorAction Stop

$sets = @{
    CiscoHealth     = @('terminal length 0', 'show version', 'show inventory', 'show environment all', 'show processes cpu sorted | exclude 0.00',
                        'show logging | include %', 'show clock', 'show ntp status', 'show spanning-tree summary', 'show cdp neighbors')
    CiscoInterfaces = @('terminal length 0', 'show ip interface brief', 'show interfaces status', 'show interfaces counters errors',
                        'show vlan brief', 'show etherchannel summary', 'show mac address-table count')
    BrocadeFC       = @('switchshow', 'fabricshow', 'firmwareshow', 'porterrshow', 'sfpshow', 'cfgshow', 'psshow', 'fanshow', 'tempshow', 'errdump')
}
$cmds = if ($Command) { $Command } else { $sets[$CommandSet] }

# Refuse anything that looks like a change, even in a custom list
$unsafe = $cmds | Where-Object { $_ -match '^\s*(conf|configure|write|copy|reload|delete|erase|no |clear|cfgsave|cfgenable|cfgadd|zonecreate|portdisable|portenable|reboot|firmwaredownload)' }
if ($unsafe) { throw "Refused, not read-only: $($unsafe -join ' ; ')" }

New-Item -ItemType Directory -Path $OutFolder -Force | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmm'

foreach ($d in $Device) {
    try {
        $s = New-SSHSession -ComputerName $d -Credential $Credential -ErrorOnUntrusted -ConnectionTimeout 15 -ErrorAction Stop
    } catch {
        Write-Warning "$d : $($_.Exception.Message)  (new or changed host key? check it, then New-SSHTrustedHost)"
        continue
    }
    try {
        $stream = New-SSHShellStream -SessionId $s.SessionId
        Start-Sleep -Seconds 1; [void]$stream.Read()            # drop the banner and prompt
        $text = New-Object System.Text.StringBuilder
        foreach ($c in $cmds) {
            $stream.WriteLine($c)
            Start-Sleep -Seconds $WaitSeconds
            [void]$text.AppendLine("##### $c")
            [void]$text.AppendLine($stream.Read())
        }
        $file = Join-Path $OutFolder "$($d -replace '[^\w.-]', '_')-$stamp.txt"
        $text.ToString() | Set-Content -LiteralPath $file -Encoding UTF8
        Write-Host "$d -> $file" -ForegroundColor Green
    } finally {
        Remove-SSHSession -SessionId $s.SessionId | Out-Null
    }
}
