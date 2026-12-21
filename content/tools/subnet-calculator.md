---
title: "Subnet calculator"
summary: "Type an IPv4 address with a prefix or mask and get the network, broadcast, host range, mask, wildcard and number of hosts."
tldr: "Enter 10.10.1.77/27 or 10.10.1.77 255.255.255.224. Everything is computed in your browser; nothing is sent anywhere."
verified: 2026-12-21
sources:
  - {title: "RFC 4632 · Classless Inter-domain Routing (CIDR)", url: "https://www.rfc-editor.org/rfc/rfc4632"}
  - {title: "RFC 1918 · Address Allocation for Private Internets", url: "https://www.rfc-editor.org/rfc/rfc1918"}
  - {title: "RFC 3021 · 31-bit prefixes on point-to-point links", url: "https://www.rfc-editor.org/rfc/rfc3021"}
---

<div class="tool" id="subnet-tool">
<input id="sn-in" class="tq" value="10.10.1.77/27" placeholder="10.10.1.77/27 or 10.10.1.77 255.255.255.224" autocomplete="off">
<div id="sn-out"></div>
</div>

## How to read it

- **Network** and **broadcast** are reserved; hosts use the range between them.
- **/31** is a special case for point-to-point links (both addresses usable, RFC 3021); **/32** is a single host.
- **Wildcard** is the inverse of the mask, used in Cisco ACLs and OSPF.

How subnetting works step by step: [IPv4 and subnetting](../learn/ipv4-subnetting.html).
