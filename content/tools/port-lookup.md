---
title: "Port lookup"
summary: "Search a port number or service name and see the protocol, usual service and the risk if it is exposed."
tldr: "Type a port (445) or a name (rdp, sql). Data comes from this site's ports table, based on the IANA registry."
verified: 2026-12-21
sources:
  - {title: "IANA · Service Name and Transport Protocol Port Number Registry", url: "https://www.iana.org/assignments/service-names-port-numbers/service-names-port-numbers.xhtml"}
---

<div class="tool" id="port-tool">
<input id="pt-in" class="tq" placeholder="445, rdp, sql, vpn…" autocomplete="off">
<div id="pt-out" class="list"></div>
</div>

Full table: [Ports and protocols](ports.html).
