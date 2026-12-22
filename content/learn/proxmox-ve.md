---
title: "Proxmox VE in detail"
summary: "Proxmox VE explained for admins coming from VMware or Hyper-V: KVM VMs and LXC containers, storage types, networking with Linux bridges and SDN, clustering, HA, backups with Proxmox Backup Server, and updates."
tldr: "Proxmox VE is a Debian-based platform that runs KVM virtual machines and LXC containers, managed from a web UI on every node. Nodes form a cluster with a shared configuration; storage can be local (ZFS, LVM), shared (NFS, iSCSI) or hyper-converged (Ceph). Back up with vzdump or Proxmox Backup Server."
verified: 2026-12-22
sources:
  - {title: "Proxmox VE · Administration Guide", url: "https://pve.proxmox.com/pve-docs/pve-admin-guide.html"}
  - {title: "Proxmox VE · Storage", url: "https://pve.proxmox.com/pve-docs/chapter-pvesm.html"}
  - {title: "Proxmox VE · Network configuration", url: "https://pve.proxmox.com/pve-docs/chapter-sysadmin.html#sysadmin_network_configuration"}
  - {title: "Proxmox VE · High Availability", url: "https://pve.proxmox.com/pve-docs/chapter-ha-manager.html"}
  - {title: "Proxmox Backup Server documentation", url: "https://pbs.proxmox.com/docs/"}
---

## Coming from VMware

| VMware | Proxmox VE |
|---|---|
| ESXi host | Proxmox VE node (Debian + KVM + LXC) |
| vCenter | No separate server: every node runs the web UI on port 8006 and the cluster shares its configuration |
| VM (VMDK) | KVM VM (qcow2, raw on LVM, ZFS zvol or Ceph RBD) |
| — | LXC container: shares the host kernel, very light |
| Datastore | Storage (ZFS, LVM-thin, directory, NFS, CIFS, iSCSI, Ceph, PBS) |
| vSwitch / port group | Linux bridge (`vmbr0`) with VLAN-aware option, or SDN zones and VNets |
| HA, vMotion | HA manager, live migration |
| VMware Tools | QEMU guest agent, VirtIO drivers |
| VADP backups | vzdump, or Proxmox Backup Server with deduplication and incremental backups |

## Storage choices

| Type | Shared | Snapshots | Typical use |
|---|---|---|---|
| ZFS (local) | No (replication possible) | Yes | Single node or two nodes with storage replication |
| LVM-thin | No | Yes | Simple local storage |
| NFS / CIFS | Yes | With qcow2 | Shared storage from a NAS |
| iSCSI + LVM | Yes | No (thick LVM) | Existing SAN |
| Ceph RBD | Yes | Yes | Hyper-converged cluster, three nodes or more |
| Proxmox Backup Server | Backup target | — | Backups with deduplication |

## Networking

- `vmbr0` is a Linux bridge, usually on a bond of physical NICs. Tick *VLAN aware* to set the VLAN tag on each VM NIC.
- Separate networks for management, corosync (cluster), storage (Ceph or iSCSI) and VM traffic when you can.
- SDN adds zones and VNets (VLAN, VXLAN, EVPN) defined once for the whole cluster.

## Cluster and HA

- `pvecm create` on the first node, `pvecm add` on the others. Configuration lives in `/etc/pve` and is the same on every node.
- At least three nodes (or two plus a QDevice) for reliable quorum.
- HA restarts a VM on another node when its node fails. A node that loses quorum while it runs HA resources fences itself with a watchdog.

## Updates and subscriptions

- Without a subscription, switch from the *enterprise* repository to the *no-subscription* repository, or updates fail. The enterprise repository gets more tested packages.
- Update node by node: migrate guests away, `apt update && apt full-upgrade`, reboot, next node.
- Read the upgrade guide before a major version upgrade (for example 8 to 9); it has a checker script (`pve8to9`).

## Pitfalls

- Install the QEMU guest agent and VirtIO drivers in VMs; without them shutdowns and consistent backups do not work well.
- ZFS likes RAM and does not like hardware RAID controllers in RAID mode: use HBA or IT mode.
- Containers are not VMs: a kernel problem affects all containers on the node, and some workloads (Docker inside LXC) need extra settings.

## Related scripts and tools

- [Proxmox VE CLI](../commands/proxmox-cli.html) and [Proxmox cluster problems](../troubleshoot/proxmox-cluster.html).
- [Virtualization platforms compared](virtualization-platforms.html).
