---
title: "Proxmox VE CLI (qm, pct, pvecm, pvesm)"
summary: "The Proxmox VE command-line tools: qm for virtual machines, pct for containers, pvecm for the cluster, pvesm for storage, vzdump for backups and pvesh for the API."
tldr: "Run these as root in a shell on a Proxmox VE node. qm manages VMs, pct manages LXC containers, pvecm manages the cluster, pvesm manages storage, vzdump and qmrestore handle backups, pvesh calls the API. Commands that only list or show are safe. Stop, destroy, rollback, delnode and expected change or remove things."
verified: 2026-12-22
sources:
  - {title: "Proxmox VE · qm(1)", url: "https://pve.proxmox.com/pve-docs/qm.1.html"}
  - {title: "Proxmox VE · pct(1)", url: "https://pve.proxmox.com/pve-docs/pct.1.html"}
  - {title: "Proxmox VE · pvecm(1)", url: "https://pve.proxmox.com/pve-docs/pvecm.1.html"}
  - {title: "Proxmox VE · Cluster Manager", url: "https://pve.proxmox.com/pve-docs/chapter-pvecm.html"}
  - {title: "Proxmox VE · pvesm(1)", url: "https://pve.proxmox.com/pve-docs/pvesm.1.html"}
  - {title: "Proxmox VE · vzdump(1)", url: "https://pve.proxmox.com/pve-docs/vzdump.1.html"}
  - {title: "Proxmox VE · qmrestore(1)", url: "https://pve.proxmox.com/pve-docs/qmrestore.1.html"}
  - {title: "Proxmox VE · pvesh(1)", url: "https://pve.proxmox.com/pve-docs/pvesh.1.html"}
  - {title: "Proxmox VE · pveam(1)", url: "https://pve.proxmox.com/pve-docs/pveam.1.html"}
---

## Before you start

- You need: a shell on a Proxmox VE node (SSH or the web console) as root. The documentation for these tools is the 9.3.1 manual pages.
- Good to know: a VM or container is addressed by its numeric ID (`<vmid>`), from 100 up. `qm` works on the node where you run it. In a cluster, use `qm migrate` to move a VM to another node.
- Good to know: `man qm`, `man pct` and so on, or `qm help <command>`, show the full options on your own version.

## VMs with qm

:::cards
## Look
qm list — all VMs on this node
qm status 100 — running or stopped
qm config 100 — the VM configuration
qm listsnapshot 100 — snapshots of the VM
## Power
qm start 100 — start (default wait is the larger of 30 s and the RAM in GiB)
qm shutdown 100 — clean shutdown, like pressing the power button
qm shutdown 100 --forceStop 1 --timeout 120 — clean shutdown, hard stop if it takes too long
qm stop 100 — stop the QEMU process at once, like pulling the plug
qm reboot 100 — shut down and start again
qm reset 100 — hard reset
## Change
qm set 100 --onboot 1 — start the VM when the node boots
qm set 100 --agent 1 — enable the QEMU guest agent option (install the agent inside the guest too)
qm disk resize 100 scsi0 +10G — grow a disk (shrinking is not supported)
qm unlock 100 — remove a stale lock after a failed task
## Snapshots, clones, templates
qm snapshot 100 before-update — create a snapshot
qm rollback 100 before-update — go back to it (later changes are lost)
qm delsnapshot 100 before-update — remove it
qm clone 9000 123 --name clx-web02 --full 1 — full clone of a VM or template
qm template 9000 — turn a VM into a template
## Move
qm migrate 100 CLX-PVE02 --online 1 — live migration to another node
qm migrate 100 CLX-PVE02 --with-local-disks 1 --online 1 — live migration with local disks
qm destroy 100 --purge — delete the VM and its disks, and remove it from backup and HA jobs
## Guest agent
qm guest cmd 100 get-osinfo — ask the agent for OS information
qm guest cmd 100 network-get-interfaces — IP addresses seen inside the guest
qm guest exec 100 -- hostname — run a command in the guest (default timeout 30 s)
:::

## Containers with pct

:::cards
## Look
pct list — containers on this node
pct status 200 — running or stopped
pct config 200 — the container configuration
pct df 200 — disk use of the container mount points
## Power and access
pct start 200 — start
pct shutdown 200 — clean shutdown
pct stop 200 — stop at once
pct enter 200 — open a root shell in the container
pct exec 200 -- uptime — run one command in the container
pct console 200 — attach to the container console
## Files
pct push 200 ./app.conf /etc/app.conf — copy a file from the node into the container
pct pull 200 /var/log/syslog ./syslog-ct200 — copy a file from the container to the node
## Change
pct set 200 --memory 2048 — change a container option (here RAM in MiB)
pct resize 200 rootfs +4G — grow a volume
pct snapshot 200 before-update — create a snapshot
pct rollback 200 before-update — go back to it
pct migrate 200 CLX-PVE02 — move the container to another node
pct destroy 200 — delete the container
:::

Container templates come from `pveam`:

```bash run
pveam update
pveam available --section system
pveam download local <template-name-from-the-list>
```

## Backup and restore

```bash run
# back up VM 100 to the storage "clx-backup", with the VM running (snapshot mode), compressed with zstd
vzdump 100 --storage clx-backup --mode snapshot --compress zstd

# keep the last 3 and 7 daily backups of VM 100 on that storage
vzdump 100 --storage clx-backup --prune-backups keep-last=3,keep-daily=7
```

`--mode` is `snapshot` (default, the guest keeps running), `suspend` or `stop`. Use `snapshot`; `suspend` exists only for compatibility. With the guest agent running, a snapshot backup freezes and thaws the guest file systems.

```bash run
# restore a VM backup as a new VM with ID 101 on the storage "local-lvm"
qmrestore /mnt/pve/clx-backup/dump/<backup-file>.vma.zst 101 --storage local-lvm --unique 1

# restore a container backup as a new container with ID 201
pct restore 201 /mnt/pve/clx-backup/dump/<backup-file>.tar.zst --storage local-lvm --unique 1
```

- `--unique 1` gives the restored guest a new random MAC address, so it does not clash with the original.
- `--force` lets a restore overwrite an existing VM with the same ID. Do not use it unless you mean it.
- The file names above are examples. List the real ones with `pvesm list clx-backup --content backup`.

## Cluster with pvecm

:::cards
## Look
pvecm status — quorum, votes and cluster name
pvecm nodes — members of the cluster
## Build
pvecm create CLX-CLUSTER — create a new cluster on this node
pvecm add 192.0.2.11 — join this node to the cluster of the node at that address
pvecm qdevice setup 192.0.2.50 — add an external vote (QDevice) for a two-node cluster
## Repair and remove
pvecm updatecerts — refresh the node certificates and SSH known_hosts after a join or removal
pvecm delnode CLX-PVE03 — remove a node from the cluster configuration
pvecm expected 1 — tell corosync to expect one vote (emergency only)
:::

Read this before you use them:

- A cluster is only writable while it has quorum, a majority of the votes. Without quorum it goes read-only. A two-node cluster loses quorum as soon as one node is down. A QDevice is the clean fix.
- `pvecm add` overwrites `/etc/pve` on the joining node, and the joining node must not hold guests yet.
- Before `pvecm delnode`: move all guests off the node, back up its local data, remove it from replication jobs, remove a QDevice if there is one, and power the node off. It must never come back on the cluster network with its old configuration.
- `pvecm expected 1` forces a node without quorum to work alone. The manual shows it as a workaround, for example when `delnode` fails for lack of quorum. Use it only when you understand the risk of two sides changing the cluster at once.

## Storage with pvesm

:::cards
## Look
pvesm status — all storages with type, state, size and use
pvesm list clx-backup — volumes on one storage
pvesm list clx-backup --content backup — only backup files
pvesm path local-lvm:vm-100-disk-0 — the path of a volume on the node
## Discover
pvesm scan nfs 192.0.2.60 — NFS exports offered by a server
pvesm scan iscsi 192.0.2.61 — iSCSI targets on a portal
## Change
pvesm add dir clx-backup --path /mnt/backup --content backup — add a directory storage for backups
pvesm remove clx-backup — delete the storage configuration (not the data)
pvesm free local-lvm:vm-100-disk-1 — delete a volume and its data
:::

## API shell with pvesh

`pvesh` calls the Proxmox API from the shell, as root. It is useful for scripts.

```bash run
pvesh get /nodes
pvesh get /cluster/resources --type vm --output-format json-pretty
pvesh usage cluster/options -v
```

`--output-format` accepts `json`, `json-pretty`, `text` and `yaml`. `pvesh ls <path>` lists the child objects of an API path.

## Pitfalls

- `qm stop` and `pct stop` do not shut the guest down cleanly. Use `shutdown` first.
- `qm rollback` and `pct rollback` throw away everything done after the snapshot.
- A VM with a stale lock after a crashed backup or migration needs `qm unlock <vmid>`. Check that no task is still running first.
- Snapshots are not backups. A snapshot lives on the same storage as the VM.
- Check the ID and the node before every `destroy`, `delnode` and `free`. They do not ask.

Related script: [clx-proxmox-report.sh](../scripts/clx-proxmox-report.html), a read-only report of cluster, guests, storage and backup coverage built on `pvesh get`.

Related: [Virtualization platforms compared](../learn/virtualization-platforms.html) · [VMware PowerCLI](powercli.html) · [Linux essentials](linux-essentials.html)
