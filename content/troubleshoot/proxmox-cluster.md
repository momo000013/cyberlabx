---
title: "Proxmox cluster and quorum problems"
summary: "Troubleshoot a Proxmox VE cluster: quorum lost, /etc/pve read-only, corosync link errors, two-node clusters and QDevice, removing a dead node safely, HA nodes that reboot."
tldr: "A Proxmox cluster needs a majority of votes (quorum). Without it the cluster file system goes read-only: you cannot start VMs or change config. Check pvecm status and the corosync links first. Corosync wants LAN latency under 5 ms on its own network. Use pvecm expected 1 only when you understand why quorum is lost."
verified: 2026-12-22
sources:
  - {title: "Proxmox VE · Cluster Manager", url: "https://pve.proxmox.com/pve-docs/chapter-pvecm.html"}
  - {title: "Proxmox VE · pvecm(1)", url: "https://pve.proxmox.com/pve-docs/pvecm.1.html"}
  - {title: "Proxmox VE · High Availability", url: "https://pve.proxmox.com/pve-docs/chapter-ha-manager.html"}
  - {title: "Proxmox VE · Proxmox Cluster File System (pmxcfs)", url: "https://pve.proxmox.com/pve-docs/chapter-pmxcfs.html"}
---

## Before you start

- You need: a root shell on a cluster node (SSH or the node console).
- Good to know: status commands only read. `pvecm expected`, `pvecm delnode` and editing `corosync.conf` change the cluster: read the warnings below first.

## Commands

:::cards
## Cluster state
pvecm status — quorum, votes, expected votes, members
pvecm nodes — node list with their IDs
corosync-cfgtool -s — state of each corosync link on this node
corosync-quorumtool -s — quorum details as corosync sees them
## Logs and services
journalctl -u corosync -u pve-cluster --since "1 hour ago" — corosync and cluster file system logs
systemctl status corosync pve-cluster — both services running?
ha-manager status — HA resources and the node that holds the master role
## Recovery (careful)
pvecm expected 1 — lower expected votes so this node is quorate alone
pvecm delnode clx-pve04 — remove a node that is powered off for good
pvecm qdevice setup 10.10.5.50 — add an external vote (QDevice)
:::

## What quorum means here

- Each node has one vote by default. The cluster is quorate when more than half of the expected votes are present.
- Without quorum the cluster switches to read-only: the cluster file system under `/etc/pve` cannot be changed, so you cannot start, create or migrate guests or edit their configuration. Running VMs keep running.
- For reliable quorum and HA use at least three nodes, or two nodes plus a QDevice.

## Symptoms and fixes

| Symptom | Cause | Fix |
|---|---|---|
| `pvecm status` shows `Quorate: No` | Too many nodes down or not reachable on the corosync network | Bring nodes back, or fix the corosync network |
| `/etc/pve` read-only, "permission denied" while root | No quorum | Same as above |
| Links flap, `[KNET] link down` in the journal | Corosync shares a busy network (storage, backup, migration) | Put corosync on its own network; add a second link |
| A two-node cluster stops when one node reboots | One vote left out of two: no majority | Add a QDevice on a third machine (`corosync-qnetd` on it) |
| HA node reboots by itself | It lost quorum while it held HA resources and fenced itself through the watchdog | Fix the network first; this is the designed behaviour |
| Cannot join a node | Same name, IP or old config present on the new node | Join only clean nodes with no guests |

## Corosync network

- The Proxmox documentation asks for latency under 5 ms between all nodes (LAN performance).
- Corosync supports up to 8 links. Each link should be on its own physical network so one failure does not drop all of them.
- Do not run backup or Ceph traffic on the only corosync link.

## Remove a dead node

1. Power off the node for good (it must never come back with its old config).
2. On a remaining node: `pvecm nodes`, then `pvecm delnode <name>`.
3. Remove `/etc/pve/nodes/<name>` once you no longer need its old guest configs.
4. To use the same server again, reinstall Proxmox VE on it, then join it as a new node.

## Pitfalls

- `pvecm expected 1` on several nodes at the same time can split the cluster in two writable halves. Use it on one node, only to get access back, and only when the other nodes are really down.
- Editing `/etc/pve/corosync.conf` with a mistake can drop the whole cluster. Copy the file first and increase `config_version` on every change.
- Snapshots or backups that hang can look like a cluster problem: check storage before touching corosync.

## Related scripts and tools

- [Proxmox VE CLI](../commands/proxmox-cli.html): qm, pct, pvecm, pvesm and vzdump.
- [Proxmox VE in detail](../learn/proxmox-ve.html).
