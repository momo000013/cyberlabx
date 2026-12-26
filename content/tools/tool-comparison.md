---
title: "Open security tools compared"
summary: "Common free and open tools by task, with their licence and what to check before using them."
tldr: "Pick by task, then check the licence: some products mix an open core with paid features."
verified: 2026-12-26
sources:
  - {title: "Wazuh", url: "https://github.com/wazuh/wazuh"}
  - {title: "Suricata", url: "https://suricata.io/"}
  - {title: "Zeek", url: "https://zeek.org/"}
  - {title: "MISP", url: "https://www.misp-project.org/"}
  - {title: "Nmap licence", url: "https://nmap.org/npsl/"}
---

## By task

| Task | Tool | Licence | Good to know |
|---|---|---|---|
| SIEM and endpoint monitoring | [Wazuh](https://github.com/wazuh/wazuh) | GPLv2 | Needs sizing and tuning |
| Network intrusion detection | [Suricata](https://suricata.io/) | GPLv2 | Rules must be updated |
| Network metadata | [Zeek](https://zeek.org/) | BSD | Rich logs, no blocking |
| Endpoint investigation | [Velociraptor](https://github.com/Velocidex/velociraptor) | AGPLv3 | Powerful: protect the server |
| Host inventory and queries | [osquery](https://github.com/osquery/osquery) | Apache 2.0 or GPLv2 | Needs a management layer |
| Vulnerability scanning | [OpenVAS](https://github.com/greenbone/openvas-scanner) | GPLv2 | Community feed is more limited than paid |
| Template-based scanning | [Nuclei](https://github.com/projectdiscovery/nuclei) | MIT | Only on systems you may test |
| Threat intelligence sharing | [MISP](https://www.misp-project.org/) | AGPLv3 | Feeds need curation |
| Port and service discovery | [Nmap](https://nmap.org/) | Nmap Public Source Licence | Check terms before bundling it |
| Password safe | [KeePassXC](https://github.com/keepassxreboot/keepassxc) | GPLv2 or v3 | Local file: back it up |

## Before you adopt one

- Who updates it, and when was the last release.
- What the free version leaves out.
- Where your data goes.
