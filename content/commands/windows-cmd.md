---
title: "Windows CMD network and system commands"
summary: "The classic Windows command-line tools still used every day: network, users and groups, services, processes, files and Group Policy."
tldr: "ipconfig, ping, tracert, nslookup, netstat, arp and route for the network; whoami, net user and net localgroup for accounts; sc and tasklist for services and processes; robocopy for files; gpresult for policies. They work everywhere, even without PowerShell."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Windows commands reference", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/windows-commands"}
  - {title: "Microsoft Learn · netstat", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/netstat"}
  - {title: "Microsoft Learn · robocopy", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/robocopy"}
---

## Before you start

- You need: Command Prompt; run as administrator for services, firewall, accounts and repair commands.
- Good to know: Display commands only read; `add`, `delete`, `set`, `start` and `stop` forms change the system.

:::cards
## IP and DNS
ipconfig /all — full IP configuration
ipconfig /flushdns — clear DNS cache
nslookup CLX-SRV01 — DNS lookup
## Reachability
ping -n 10 10.10.1.1 — 10 pings
tracert -d 8.8.8.8 — path without name resolution
pathping 10.30.1.10 — path with packet loss per hop
## Connections
netstat -ano — all connections and listening ports with PID
netstat -ano | findstr :3389 — who uses port 3389
arp -a — ARP cache
route print — routing table
## Firewall and Wi-Fi
netsh advfirewall show allprofiles — firewall state per profile
netsh wlan show interfaces — Wi-Fi signal and network
## Accounts
whoami /all — user, groups and privileges of this session
net user clx.user /domain — domain account details
net localgroup administrators — local admins
## Services and processes
sc query state= all — all services
sc qc Spooler — configuration of a service
tasklist /svc — processes and the services they host
taskkill /PID 1234 /F — force-stop a process
## Files
robocopy D:\Data \\CLX-FS01\Data /MIR /COPY:DAT /R:1 /W:1 /LOG:C:\Temp\copy.log — mirror a folder (deletes extra files at destination)
icacls D:\Data — NTFS permissions
## Policy and system
gpresult /r — applied GPOs
systeminfo — OS, uptime, hotfixes
shutdown /r /t 0 — restart now
:::

## Pitfalls

- `robocopy /MIR` **deletes** files at the destination that are not in the source. Check the paths twice, test with `/L` (list only) first.
- `netstat -b` (show executable) needs an admin prompt and is slow; `-o` with the PID is usually enough.
- `sc` needs a space after `=` (`state= all`), it is not a typo.

Related: [PowerShell essentials](powershell-essentials.html) · [Windows troubleshooting](../troubleshoot/windows-troubleshooting.html)
