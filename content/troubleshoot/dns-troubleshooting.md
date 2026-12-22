---
title: "DNS does not resolve"
summary: "Find why a name does not resolve or resolves wrong: client cache, resolver, forwarders, zone records, split DNS and Active Directory specifics."
tldr: "Ask the same question to each layer: the client cache, the configured DNS server, a public resolver, the authoritative server. Where the answers differ is where the problem is. In AD, clients must only use AD DNS servers."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Resolve-DnsName", url: "https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname"}
  - {title: "Microsoft Learn · ipconfig", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig"}
  - {title: "Microsoft Learn · Troubleshoot DNS client name resolution issues", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-client/networking/troubleshoot-dns-client-resolution-issues"}
  - {title: "Microsoft Learn · Best practices for DNS client settings", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/best-practices-for-dns-client-settings"}
  - {title: "RFC 1034 · Domain Names, Concepts and Facilities", url: "https://www.rfc-editor.org/rfc/rfc1034"}
---

## Before you start

- You need: A client that shows the problem; DNS server rights for the server checks.
- Good to know: Lookups only read; flushing a cache or editing a record changes behaviour.

## Ask each layer

| Step | Command | What it tells you |
|---|---|---|
| 1. Which DNS servers does the client use? | `Get-DnsClientServerAddress -AddressFamily IPv4` | Wrong or public server on a domain PC? |
| 2. What is in the client cache? | `ipconfig /displaydns` | An old answer still cached |
| 3. Ask the configured server directly | `Resolve-DnsName www.cyberlabx.lab -Server 10.10.1.10 -DnsOnly` | Server side answer |
| 4. Ask a public resolver (public names) | `Resolve-DnsName www.example.com -Server 1.1.1.1` | Internet view |
| 5. Ask the authoritative server | `Resolve-DnsName example.com -Type NS`, then `-Server <that NS>` | The truth at the source |
| 6. Clear the cache and retry | `ipconfig /flushdns` | Was it only cache? |

## Common causes

| Symptom | Cause | Fix |
|---|---|---|
| Domain PC slow to log on, GPO errors | Public DNS (8.8.8.8) set as secondary | Only AD DNS servers on domain members |
| Internal name works by FQDN, not short name | DNS suffix search list | Set the suffix by DHCP option 15 or GPO |
| New record not seen | TTL / negative caching | Wait for TTL or flush caches (client and server) |
| Internet names fail, internal work | Forwarders or root hints broken on the DNS server | Check forwarders, outbound UDP/TCP 53 |
| Same name, different answers inside and outside | Split DNS, or a stale copy of the zone | Check which zone each server hosts |
| Reverse lookup fails | Missing PTR or reverse zone | Create the reverse zone, enable PTR updates |

## Active Directory checks

```powershell run
nltest /dsgetdc:cyberlabx.lab
```

```powershell run
Resolve-DnsName _ldap._tcp.dc._msdcs.cyberlabx.lab -Type SRV
```

```powershell run
dcdiag /test:dns /v
```

`dcdiag /test:dns` runs on a domain controller and checks delegations, forwarders, dynamic updates and records registration.

## Pitfalls

- `nslookup` uses its own resolver logic and can disagree with the OS. On Windows trust `Resolve-DnsName`.
- The **hosts file** (`C:\Windows\System32\drivers\etc\hosts`) wins over DNS. Check it when only one PC is wrong.
- Browsers may use their own DNS-over-HTTPS resolver and bypass your internal DNS. Control it by policy.
