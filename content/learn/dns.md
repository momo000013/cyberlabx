---
title: "How DNS works"
summary: "Resolution step by step, the record types you will meet, caching and TTL, and the commands to query and debug DNS."
tldr: "A client asks its resolver; the resolver walks root → TLD → authoritative server and caches the answer for the TTL. Most \"network problems\" are DNS problems - always check resolution first."
verified: 2026-12-21
sources:
  - {title: "RFC 1034 · Domain Names, Concepts and Facilities", url: "https://www.rfc-editor.org/rfc/rfc1034"}
  - {title: "RFC 1035 · Domain Names, Implementation and Specification", url: "https://www.rfc-editor.org/rfc/rfc1035"}
  - {title: "RFC 2782 · DNS SRV records", url: "https://www.rfc-editor.org/rfc/rfc2782"}
  - {title: "RFC 3596 · DNS Extensions to Support IPv6 (AAAA)", url: "https://www.rfc-editor.org/rfc/rfc3596"}
  - {title: "RFC 8659 · DNS Certification Authority Authorization (CAA)", url: "https://www.rfc-editor.org/rfc/rfc8659"}
  - {title: "Microsoft Learn · Resolve-DnsName", url: "https://learn.microsoft.com/en-us/powershell/module/dnsclient/resolve-dnsname"}
  - {title: "Microsoft Learn · ipconfig", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/ipconfig"}
---

## How a name is resolved

![dns resolution diagram](../img/dns-resolution.svg)


1. The application asks the OS for `www.example.com`.
2. The OS checks its **local cache** and the **hosts file**.
3. If not found, it asks its configured **resolver** (your DNS server or the ISP's).
4. The resolver, if it has no cached answer, asks a **root server**: "who handles `.com`?"
5. The root answers with the **.com TLD servers**.
6. The TLD servers answer with the **authoritative servers** for `example.com`.
7. The authoritative server returns the record.
8. The resolver caches it for its **TTL** and returns it to the client.

Queries normally use **UDP 53**. Large answers and zone transfers use **TCP 53**.

## Record types

| Type | Holds | Example |
|---|---|---|
| A | IPv4 address | `www → 192.0.2.10` |
| AAAA | IPv6 address | `www → 2001:db8::10` |
| CNAME | Alias to another name | `mail → mail.provider.example` |
| MX | Mail server, with priority | `10 mx1.cyberlabx.lab` |
| TXT | Free text: SPF, DKIM, DMARC, domain verification | `v=spf1 mx -all` |
| NS | Authoritative name servers of the zone | `ns1.provider.example` |
| SOA | Zone master data: primary server, serial, timers | |
| PTR | Reverse lookup, IP to name | `10.2.0.192.in-addr.arpa → www` |
| SRV | Service location with port | `_ldap._tcp.cyberlabx.lab` (Active Directory) |
| CAA | Which certificate authorities may issue certificates | `0 issue "letsencrypt.org"` |

## Commands

:::cards
## Query
Resolve-DnsName www.example.com — Windows, A and AAAA
Resolve-DnsName example.com -Type MX — Windows, mail servers
Resolve-DnsName example.com -Server 1.1.1.1 — ask a specific server
nslookup -type=TXT example.com — Windows and Linux
dig example.com MX +short — Linux, short answer
## Cache
ipconfig /displaydns — Windows, show client cache
ipconfig /flushdns — Windows, clear client cache
Clear-DnsClientCache — Windows, PowerShell
## Active Directory
Resolve-DnsName _ldap._tcp.cyberlabx.lab -Type SRV — find domain controllers
nltest /dsgetdc:cyberlabx.lab — DC locator test
ipconfig /registerdns — re-register this host in DNS
:::

```bash run
dig +trace www.example.com
```

`+trace` shows each step from the root servers down: the best way to see where resolution breaks.

## Pitfalls

- After changing a record, clients keep the old answer until the **TTL** expires. Lower the TTL a day before a migration.
- A **CNAME cannot sit at the zone apex** (`example.com` itself) next to other records. Use A records or your provider's alias feature.
- Domain-joined Windows clients must use the **AD DNS servers only**. Adding a public resolver as secondary causes random logon and GPO failures.
- `nslookup` uses its own resolver logic and ignores some OS settings. On Windows, `Resolve-DnsName` shows what the OS really does.
