---
title: Test-ClxTcpPorts.ps1
summary: Tests a list of TCP ports on several hosts and saves a CSV report. Read-only.
tldr: Give it hosts and ports, it tells you which ones answer on TCP. It changes nothing on the hosts.
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Test-NetConnection", url: "https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection"}
  - {title: "Microsoft Learn · Export-Csv", url: "https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/export-csv"}
---

[Download the script](https://github.com/momo000013/cyberlabx/blob/main/scripts/powershell/Test-ClxTcpPorts.ps1)

## What to adapt

The three values at the top of the script: `$ComputerName`, `$Port` and `$OutFile`. Or pass them as parameters.

```powershell run
.\Test-ClxTcpPorts.ps1 -ComputerName CLX-DC01,CLX-EX01 -Port 53,389,443 -OutFile C:\Reports\ports.csv
```

## Example output

```text
Host     Port  Open RemoteIP    TestedAt
----     ----  ---- --------    --------
CLX-EX01  445 False 10.10.1.20  2026-12-21 08:02:11
CLX-DC01   53  True 10.10.1.10  2026-12-21 08:02:04
CLX-DC01  389  True 10.10.1.10  2026-12-21 08:02:05
```

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+ on Windows
- No admin rights

Related: [TCP vs UDP](../learn/tcp-vs-udp.html)
