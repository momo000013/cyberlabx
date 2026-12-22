---
title: "Nutanix AHV basics"
summary: "Cluster, Controller VM, Prism and the health checks you run first."
tldr: "Each node runs a hypervisor and a Controller VM that serves storage. Prism Element manages one cluster, Prism Central several. Run NCC before upgrades and after an outage."
verified: 2026-12-22
sources:
  - {title: "Nutanix · Running NCC", url: "https://portal.nutanix.com/page/documents/details?targetId=Web-Console-Guide-Prism-v7_6%3Ancc-ncc-checks-running-t.html"}
  - {title: "Nutanix · Cluster recovery checks", url: "https://portal.nutanix.com/page/documents/kbs/details?targetId=kA07V000000LXhTSAW"}
  - {title: "Nutanix · Default password checks", url: "https://portal.nutanix.com/page/documents/kbs/details?targetId=kA00e000000LKXcCAO"}
---

## The pieces

| Piece | Role |
|---|---|
| Node | Server with a hypervisor (AHV, or another) |
| CVM | Controller VM on each node, serves the storage |
| Prism Element | Management of one cluster |
| Prism Central | Management of several clusters |
| NCC | Nutanix Cluster Check, the health checks |

## First checks (on a CVM)

```bash run
cluster status | grep -v UP
ncc health_checks run_all
```

```bash run
acli vm.list
```

## Security basics

- Change the default passwords (CVM, hypervisor, Prism, IPMI): NCC has checks for this.
- Run NCC before every upgrade and resolve anything that is not INFO or PASS.
