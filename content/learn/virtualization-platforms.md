---
title: "Virtualization platforms compared"
summary: "VMware vSphere / VCF, Proxmox VE, KVM on Ubuntu or RHEL, Red Hat OpenShift Virtualization and Hyper-V side by side, how to migrate off VMware, and where VDI (Omnissa Horizon, Citrix, AVD) fits after the Broadcom changes."
tldr: "All the alternatives except Hyper-V run on the same Linux engine, KVM/QEMU. Proxmox VE is the closest to vSphere for a small or mid-size team. OpenShift Virtualization suits shops moving to Kubernetes anyway. Horizon is no longer a VMware/Broadcom product: it is Omnissa Horizon."
verified: 2026-12-21
sources:
  - {title: "Broadcom · VVF Specific Program Documentation (per-core licensing)", url: "https://ftpdocs.broadcom.com/cadocs/0/VVF_SPD_June2026.pdf"}
  - {title: "Broadcom KB · Counting cores for VCF and VVF", url: "https://knowledge.broadcom.com/external/article/313548/vmware-end-of-availability-of-perpetual-licensing-and-saas-services.html"}
  - {title: "Otava · VMware licensing: 16-core and 72-core minimums", url: "https://www.otava.com/blog/simplifying-vmware-licensing/"}
  - {title: "Proxmox · Proxmox VE 9.3 press release", url: "https://www.proxmox.com/en/about/press-releases/proxmox-virtual-environment-9-3"}
  - {title: "Proxmox wiki · Migrate to Proxmox VE", url: "https://pve.proxmox.com/wiki/Migrate_to_Proxmox_VE"}
  - {title: "Red Hat · Migration Toolkit for Virtualization", url: "https://docs.redhat.com/en/documentation/migration_toolkit_for_virtualization/"}
  - {title: "VMware EUC blog · Introducing Omnissa", url: "https://blogs.vmware.com/euc/2024/04/introducing-omnissa-the-former-vmware-end-user-computing-business.html"}
  - {title: "Citrix · LTSR lifecycle", url: "https://citrix.com/support/product-lifecycle/product-matrix.html"}
  - {title: "Microsoft Learn · Hyper-V in Windows Server", url: "https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/hyper-v-overview"}
  - {title: "Microsoft Learn · Azure Virtual Desktop", url: "https://learn.microsoft.com/en-us/azure/virtual-desktop/"}
  - {title: "Microsoft Learn · Remote Desktop Services overview", url: "https://learn.microsoft.com/en-us/windows-server/remote/remote-desktop-services/remote-desktop-services-overview"}
---

## The landscape

| Platform | Hypervisor | Management | Typical fit |
|---|---|---|---|
| **VMware vSphere / VCF** (Broadcom) | ESXi | vCenter | Large estates already on VMware, widest hardware and backup ecosystem |
| **Proxmox VE** | KVM/QEMU + LXC containers | Web UI on every node, clustered; Proxmox Datacenter Manager for several clusters | SMB to mid-size, labs, teams leaving VMware who want a similar experience |
| **KVM on Ubuntu or RHEL** | KVM/QEMU | libvirt / `virsh`, Cockpit, or your own automation | Linux-heavy teams, automation-first setups |
| **Red Hat OpenShift Virtualization** | KVM via KubeVirt | OpenShift (Kubernetes) | VMs and containers on one platform, teams already running OpenShift |
| **Microsoft Hyper-V** | Hyper-V | Hyper-V Manager, Failover Cluster Manager, Windows Admin Center, SCVMM | Windows shops, licensing bundled with Windows Server Datacenter |

## What changed with Broadcom

- VMware is now sold as **subscriptions per physical core** (VMware Cloud Foundation and vSphere Foundation bundles). Every core of a licensed host counts, with a **minimum of 16 cores per CPU**: a 10-core CPU is billed as 16.
- Broadcom also introduced a minimum quantity per purchase (72 cores, from April 2025), which hits small sites hardest.
- Security advisories (VMSA), downloads and KBs moved to the Broadcom support portal. The advisory list stays readable without login (see [Links › Virtualization](../links/virtualization.html)).
- The end-user computing division (Horizon, Workspace ONE, App Volumes) was sold to KKR and is now **Omnissa**. Horizon documentation and downloads are on omnissa.com.

Check the current terms with your reseller before any decision: licensing rules have changed several times since 2024.

## Proxmox VE in short

- Debian-based, open source; the paid subscription gives the enterprise repository and support. Proxmox VE 9.3 (November 2026) is based on Debian 13. Proxmox VE 8 reached end of life in August 2026.
- Clusters with live migration and HA, ZFS and Ceph built in, Proxmox Backup Server for deduplicated, verified backups.
- **Coming from ESXi:** the import wizard (since Proxmox VE 8.2) adds an ESXi host as a storage and imports VMs with most of their settings. Remove VMware Tools first, and install the VirtIO drivers in Windows guests.

## KVM / libvirt "by hand"

The same engine as Proxmox and OpenShift, without the platform. You manage hosts with `virsh`, `virt-install` and Cockpit, storage with LVM, ZFS or NFS, and HA with Pacemaker or your own automation. Cheap and flexible, but you build what vCenter gave you.

```bash run
virsh list --all                 # VMs on this host
virsh dominfo CLX-SRV01          # CPU, memory, state
virsh snapshot-list CLX-SRV01    # snapshots
virsh migrate --live CLX-SRV01 qemu+ssh://clx-kvm02/system
```

## OpenShift Virtualization

VMs become Kubernetes objects (KubeVirt), managed with the same tools, RBAC, network policies and GitOps as containers. The **Migration Toolkit for Virtualization** imports VMs from vSphere, OpenStack or OVA files, cold (VM off) or warm (most data copied while the VM runs, short cut-over). Best when the organisation is moving to OpenShift anyway; heavy if you only need to run VMs.

## VDI after Broadcom

| Product | Owner | Notes |
|---|---|---|
| **Omnissa Horizon 8** | Omnissa (ex VMware EUC, KKR) | On-premises or hybrid; runs on vSphere and on other platforms listed in its docs |
| **Citrix Virtual Apps and Desktops / DaaS** | Cloud Software Group | On-premises (CVAD) or cloud (DaaS). An LTSR reaches end of life 3 years after release |
| **Azure Virtual Desktop** | Microsoft | Multi-session Windows in Azure |
| **Windows 365** | Microsoft | One cloud PC per user, fixed monthly price |
| **Microsoft RDS** | Microsoft | Session hosts on any hypervisor; see [RDP hardening](../harden/rdp-hardening.html) |

## Migrating off VMware: checklist

1. **Inventory**: VMs, sizes, OS, snapshots, RDMs, special hardware (USB, GPU, dongles). [Get-ClxOldSnapshots](../scripts/get-clxoldsnapshots.html) and [Get-ClxEsxDriverFirmware](../scripts/get-clxesxdriverfirmware.html) help.
2. **Backup**: confirm your backup product supports the target hypervisor before you move anything.
3. **Pilot**: migrate non-critical Linux and Windows VMs first; check drivers (VirtIO), network and boot (BIOS vs UEFI, Secure Boot).
4. **Remove VMware Tools** before or right after conversion; install the guest agent of the new platform.
5. **Licences inside guests**: some software ties its licence to the virtual hardware and may need re-activation.
6. **Decommission** only after a full backup cycle has run on the new platform.
