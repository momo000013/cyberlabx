---
title: "Hands-on labs"
summary: "How to build a small home lab for systems and security practice - hardware, free software, a reference layout, and lab rules."
tldr: "One PC with 32 GB of RAM and a free hypervisor runs a full lab - firewall, domain controller, Windows and Linux clients, a SIEM and an attack box - on an isolated network. Use evaluation licences, snapshot before each exercise, never connect the lab to production."
verified: 2026-12-21
sources:
  - {title: "Microsoft Evaluation Center", url: "https://www.microsoft.com/en-us/evalcenter"}
  - {title: "Proxmox VE", url: "https://www.proxmox.com/en/products/proxmox-virtual-environment/overview"}
  - {title: "pfSense Community Edition", url: "https://www.pfsense.org/download/"}
  - {title: "Security Onion", url: "https://securityonionsolutions.com/"}
  - {title: "Kali Linux", url: "https://www.kali.org/"}
---

## Hardware

| Need | Minimum | Comfortable |
|---|---|---|
| RAM | 16 GB | 32-64 GB |
| CPU | 4 cores | 8+ cores |
| Disk | 500 GB SSD | 1 TB NVMe |

A used small business desktop or mini PC is enough.

## Free software

| Role | Options |
|---|---|
| Hypervisor | Proxmox VE, Hyper-V (Windows Pro), VirtualBox |
| Firewall / router | pfSense CE, OPNsense, Sophos Firewall Home Edition |
| Windows Server / client | 180-day / 90-day evaluations from the Microsoft Evaluation Center |
| Linux | Ubuntu Server, Debian, Rocky Linux |
| SIEM / monitoring | Wazuh, Security Onion |
| Attack box | Kali Linux |

## Reference layout

```text
               Internet
                  │
          [ Lab firewall ]  (only outbound, no inbound)
       ┌──────────┼───────────┬──────────────┐
   VLAN 10     VLAN 20      VLAN 30        VLAN 99
   Servers     Clients      Attack         Management
   CLX-DC01    CLX-WS01     Kali           Hypervisor UI
   CLX-SRV01   CLX-WS02                    SIEM (Wazuh)
```

Domain: `cyberlabx.lab`, servers `CLX-DC01`, `CLX-SRV01`…: the same example names as everywhere on this site, so the guides work as written.

## Exercises to start with

1. Build the domain: DC, DNS, DHCP, two clients, a file server.
2. Deploy Sysmon and a SIEM agent, then check you see logons and process creation.
3. Run the [attack then detect](../harden/attack-detect.html) loop on password spraying and Kerberoasting.
4. Run PingCastle and fix the top findings.
5. Break DNS on purpose and troubleshoot it with the [DNS page](../learn/dns.html).

## Lab rules

- **Isolate** the lab: no route to your home or work network, outbound internet only through the lab firewall.
- **Snapshot** before each exercise, revert after.
- Use **lab-only passwords**, never your real ones.
- Malware samples only in a dedicated, disconnected VM.
