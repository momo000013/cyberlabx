---
title: "Stale DNS records in Active Directory: risk and clean-up"
summary: "Why old records in AD-integrated DNS are a security problem, how aging and scavenging work, how to enable them safely on one server, and what else limits the abuse of a reused IP address."
tldr: "A record left by a machine that is gone still points to an IP address that DHCP will give to someone else. Enable aging on the zone and scavenging on one DNS server, check timestamps first, and require LDAP signing on domain controllers."
verified: 2026-12-24
attack: [T1584.001]
sources:
  - {title: "SCRT blog · Exploiting stale ADIDNS entries (Alain Mowat, 25 Sep 2023)", url: "https://blog.scrt.ch/2023/09/25/exploiting-stale-adidns-entries/"}
  - {title: "Microsoft Learn · DNS aging and scavenging", url: "https://learn.microsoft.com/en-us/windows-server/networking/dns/aging-scavenging"}
  - {title: "Microsoft Learn · Configure DNS aging and scavenging", url: "https://learn.microsoft.com/en-us/windows-server/networking/dns/configure-aging-scavenging"}
  - {title: "Microsoft Learn · Enable LDAP signing in Windows Server", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/enable-ldap-signing-in-windows-server"}
---

## Why it is a security problem

1. `CLX-PC042` gets 10.10.20.57 from DHCP and registers its name in DNS.
2. The PC is switched off for good. Its DNS record stays.
3. DHCP gives 10.10.20.57 to another device.
4. That device now answers to the name `CLX-PC042`, without having changed anything in DNS.

If the new device belongs to an attacker, other systems trust a name that is no longer the right machine. Firewall or network access rules written for that address apply to it too. As no record was modified, DNS logs show nothing unusual.

**Aging and scavenging are off by default** in Windows DNS, so this is the normal state of many domains.

## How the clean-up works

| Term | Meaning | Default |
|---|---|---|
| No-refresh interval | The record's date cannot be renewed yet | 7 days |
| Refresh interval | The machine may renew the date | 7 days |
| Scavenging period | How often the server deletes what is stale | 7 days |

A record is stale after both intervals: 14 days by default, and up to 21 days until it is actually deleted. **Static records have no date and are never scavenged.**

Both parts are needed: **aging** on the zone, and **scavenging** on a server.

## Enable it safely

1. **Look at the dates first**: find old records and check whether an important server is among them.
2. **Protect critical records**: servers, appliances and aliases should be static.
3. **Enable aging on the zone** and wait. The zone keeps one refresh interval of protection at first.
4. **Choose one scavenging server** per zone: easier to follow than several.
5. **Enable scavenging** on that server, then check what was removed.

## Commands

:::cards
## Read the state
Get-DnsServerScavenging -ComputerName CLX-DC01 — scavenging on this server
Get-DnsServerZoneAging -ComputerName CLX-DC01 -Name cyberlabx.lab — aging on the zone
Get-DnsServerResourceRecord -ComputerName CLX-DC01 -ZoneName cyberlabx.lab -RRType A | Where-Object { $_.Timestamp -and $_.Timestamp -lt (Get-Date).AddDays(-30) } — dynamic records older than 30 days
## Enable (changes the system)
Set-DnsServerZoneAging -ComputerName CLX-DC01 -Name cyberlabx.lab -Aging $true -ScavengeServers 10.10.1.10 — aging, with a single scavenging server
Set-DnsServerScavenging -ComputerName CLX-DC01 -ScavengingState $true -ScavengingInterval 7.00:00:00 — scavenging every 7 days
:::

Do this in a lab first and back up the zone: a wrong interval can delete records that are still in use.

## Match DHCP and DNS

With a short DHCP lease, an address is reused long before the 14 days are over. Scavenging then reduces the problem without closing it. Two options help: make leases longer on workstation networks, or let the DHCP server register the records and delete them when the lease ends.

## Limit what a reused name allows

| Measure | Why |
|---|---|
| Require LDAP signing on domain controllers, and channel binding | Blocks the relay of an authentication to LDAP |
| Restrict who can add computers to the domain | Fewer accounts usable in the next step of the attack |
| Mark admin accounts "sensitive and cannot be delegated" | They cannot be impersonated through delegation |
| Watch changes to `msDS-KeyCredentialLink` and `msDS-AllowedToActOnBehalfOfOtherIdentity` | These two attributes are used to take over a computer account |

Before requiring LDAP signing, look for event **2887** in the Directory Service log of the domain controllers: it counts the clients that would stop working. Event **2889** names them once extra logging is on.

## Pitfalls

- Do not run scavenging on several servers "to be safe": it only makes deletions harder to trace.
- Do not write firewall or network access rules that trust a workstation by its IP address alone.
- Removing a PC from AD does not remove its DNS record: add that step to your decommissioning list.

## Related scripts and tools

- Script [Find-ClxDnsRecord](../scripts/find-clxdnsrecord.html): find records and flag the old ones.
- Script [Find-ClxDhcpLease](../scripts/find-clxdhcplease.html): who has the address now.
- [Active Directory hardening](ad-hardening.html), [How DNS works](../learn/dns.html), [DNS troubleshooting](../troubleshoot/dns-troubleshooting.html).

## Credit

Topic inspired by research published on the [SCRT blog](https://blog.scrt.ch/2023/09/25/exploiting-stale-adidns-entries/) by Alain Mowat. Read the original for the full attack path.
