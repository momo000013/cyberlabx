---
title: "PowerShell essentials"
summary: "The PowerShell commands and patterns an admin uses every day: help, objects, filtering, remoting, files, services, events and output."
tldr: "Everything in PowerShell is an object. Find commands with Get-Command, read Get-Help, filter with Where-Object, pick fields with Select-Object, export with Export-Csv. Use Invoke-Command for many servers at once."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · PowerShell documentation", url: "https://learn.microsoft.com/en-us/powershell/"}
  - {title: "Microsoft Learn · about_Remote", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_remote"}
  - {title: "Microsoft Learn · about_Execution_Policies", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies"}
  - {title: "Microsoft Learn · Get-WinEvent", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent"}
---

## Before you start

- You need: Windows PowerShell 5.1 or PowerShell 7; an elevated console for system and security data.
- Good to know: `Get-` commands only read; check other verbs with `-WhatIf` when the command supports it.

:::cards
## Find and learn
Get-Command *dns* — find commands by name
Get-Help Get-Service -Examples — examples for a command
Get-Service | Get-Member — properties and methods of the objects
Update-Help -UICulture en-US — download local help (admin)
## Filter and shape
Get-Process | Where-Object CPU -gt 100 — filter objects
Get-Service | Select-Object Name, Status, StartType — pick columns
Get-ChildItem | Sort-Object Length -Descending | Select-Object -First 10 — top 10 largest files
Get-EventLog -List | Format-Table -AutoSize — table output
## Export
Get-Service | Export-Csv C:\Temp\services.csv -NoTypeInformation — to CSV
Get-Process | ConvertTo-Json -Depth 2 — to JSON
Get-Service | Out-GridView — sortable window (Windows only)
## Remote
Enter-PSSession -ComputerName CLX-SRV01 — interactive remote shell
Invoke-Command -ComputerName CLX-SRV01, CLX-SRV02 -ScriptBlock { Get-Service W32Time } — run on many
Test-WSMan CLX-SRV01 — is WinRM reachable
## Files
Get-ChildItem C:\Logs -Recurse -Filter *.log — find files
Select-String -Path C:\Logs\*.log -Pattern "error" — grep
Get-Content C:\Logs\app.log -Tail 50 -Wait — tail -f
Get-FileHash .\setup.exe -Algorithm SHA256 — file hash
## System
Get-CimInstance Win32_OperatingSystem | Select-Object Caption, LastBootUpTime — OS and last boot
Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 5 — last updates
Get-Service | Where-Object Status -eq Stopped — stopped services
Restart-Service Spooler — restart a service
## Network
Get-NetIPConfiguration — IP, gateway, DNS per adapter
Test-NetConnection CLX-SRV01 -Port 443 — TCP port test
Resolve-DnsName cyberlabx.lab -Type SOA — DNS query
Get-NetTCPConnection -State Established — active connections
## Events
Get-WinEvent -LogName System -MaxEvents 20 — last 20 events
Get-WinEvent -FilterHashtable @{LogName='System'; Level=2; StartTime=(Get-Date).AddDays(-1)} — errors, last 24 h
:::

## Patterns worth knowing

```powershell extract
# Ask for credentials once, never write a password in a script
$cred = Get-Credential

# Run safely: see what would happen first
Stop-Service -Name Spooler -WhatIf

# Handle errors properly
try {
    Get-Item C:\DoesNotExist -ErrorAction Stop
} catch {
    Write-Warning "Not found: $($_.Exception.Message)"
}

# Loop over a list of servers from a file
Get-Content .\servers.txt | ForEach-Object {
    [pscustomobject]@{ Server = $_; Online = Test-Connection $_ -Count 1 -Quiet }
}
```

## Execution policy

```powershell run
Get-ExecutionPolicy -List
```

The execution policy is a safety net against running scripts by accident, **not a security boundary**. `RemoteSigned` is a sensible default for admin workstations.

## Pitfalls

- `Format-Table` and `Format-List` are for the screen only. Put them **last**; never pipe them into `Export-Csv`.
- Windows PowerShell 5.1 and PowerShell 7 can be installed side by side; some modules (Exchange, older RSAT) still need 5.1.
- `Invoke-Expression` on text from outside is a code-injection risk. Avoid it.

More: [scripts library](../scripts/index.html).
