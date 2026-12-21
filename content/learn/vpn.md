---
title: "How a VPN works"
summary: "Tunnels, site-to-site vs remote access, IPsec vs SSL/TLS vs WireGuard, split tunnelling and how to secure a VPN gateway."
tldr: "A VPN wraps your packets in an encrypted tunnel to a gateway, so traffic crosses the internet as if on a private link. IPsec (IKEv2) is the standards-based choice; NSA and CISA advise against proprietary SSL/TLS VPN tunnels. The VPN gateway is itself a top target - patch it first and enforce MFA."
verified: 2026-12-21
sources:
  - {title: "RFC 4301 · Security Architecture for the Internet Protocol (IPsec)", url: "https://www.rfc-editor.org/rfc/rfc4301"}
  - {title: "RFC 7296 · Internet Key Exchange Protocol Version 2 (IKEv2)", url: "https://www.rfc-editor.org/rfc/rfc7296"}
  - {title: "WireGuard · Protocol and cryptography", url: "https://www.wireguard.com/protocol/"}
  - {title: "NIST SP 800-77 Rev. 1 · Guide to IPsec VPNs", url: "https://csrc.nist.gov/pubs/sp/800/77/r1/final"}
  - {title: "CISA and NSA · Selecting and Hardening Remote Access VPN Solutions", url: "https://www.cisa.gov/news-events/alerts/2021/09/28/cisa-and-nsa-release-guidance-selecting-and-hardening-vpns"}
  - {title: "Microsoft Learn · About Always On VPN", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-access/overview-always-on-vpn"}
---

## How it works, step by step

![vpn tunnel diagram](../img/vpn-tunnel.svg)


1. The client (or branch firewall) and the gateway **authenticate** each other: certificates, pre-shared key, or user + MFA.
2. They **agree on keys** (IKE for IPsec, a TLS handshake for SSL VPNs, Noise for WireGuard).
3. Each packet is **encrypted and wrapped** in a new outer packet addressed to the gateway.
4. The gateway **unwraps** it and forwards the original packet into the internal network.
5. Replies follow the same tunnel back.

## Types

| Type | Who | Protocols | Notes |
|---|---|---|---|
| Site-to-site | Network ↔ network | IPsec (IKEv2) | Always on, between firewalls |
| Remote access, client | User ↔ company | IPsec, SSL/TLS (vendor clients), WireGuard | Full network access |
| Clientless / portal | User's browser ↔ apps | HTTPS | Access to selected web apps only |
| ZTNA | User ↔ one application | Vendor specific | Per-app access, see [Zero Trust](zero-trust.html) |

## Ports

| Protocol | Ports |
|---|---|
| IPsec IKE / NAT-T | UDP 500, UDP 4500 (+ ESP, IP protocol 50) |
| SSL/TLS VPN | TCP 443 (some also use UDP 443 / DTLS) |
| OpenVPN | UDP 1194 by default |
| WireGuard | UDP 51820 by default |

## Split vs full tunnel

- **Full tunnel**: all traffic goes through the company. More control, more load.
- **Split tunnel**: only company networks go through the VPN, internet goes direct. Less load, less visibility.

## Check

:::cards
## Windows client
Get-VpnConnection — built-in VPN profiles
route print -4 — which networks go through the tunnel
## Windows Always On VPN

Microsoft's built-in VPN for managed Windows devices:

- **Device tunnel**: connects before the user signs in (so GPO, password reset and remote support work at the logon screen). Domain-joined Windows Enterprise or Education only, and **IKEv2 only**.
- **User tunnel**: connects after logon, with the user's identity. IKEv2, with SSTP (TLS on 443) as a fallback when a firewall or proxy blocks IKE.
- Both can run at the same time, with separate profiles. Profiles are pushed with Intune or a script, not configured by hand.

## Linux / WireGuard
wg show — peers, last handshake, traffic
ip route — routes via the tunnel interface
## Cisco IOS (IPsec)
show crypto ikev2 sa — IKE phase
show crypto ipsec sa — tunnels and packet counters
:::

## Hardening

- **Patch the VPN gateway first.** Fortinet, Ivanti, Cisco, Palo Alto and Citrix VPN flaws are among the most exploited every year.
- **MFA on every remote login.** Stolen VPN passwords are a leading ransomware entry point.
- Prefer **standards-based IPsec/IKEv2** VPNs and disable any custom SSL/TLS tunnel fallback, as NSA and CISA recommend.
- Do not manage the VPN gateway through the VPN itself: use a separate management network.
- Disable legacy protocols (PPTP, L2TP without IPsec, IKEv1 aggressive mode, TLS 1.0/1.1).
- Restrict what VPN users can reach: a VPN user should not see the whole network.
- Log logins and alert on impossible travel or logins from unusual countries.
