---
title: "Virtualization: VMware, Proxmox, KVM, OpenShift, Hyper-V"
summary: "Official documentation, compatibility guides and security advisories for VMware vSphere / VCF (Broadcom), Proxmox VE, KVM / QEMU / libvirt, Ubuntu, Red Hat OpenShift Virtualization and Hyper-V."
tldr: "Before any upgrade: check the compatibility guide (VMware) or the release notes and upgrade wiki (Proxmox). Subscribe to the security advisories of the hypervisor you run: hypervisor and vCenter flaws are a favourite ransomware entry point."
verified: 2026-12-21
sources:
  - {title: "Broadcom · VMware security advisories", url: "https://support.broadcom.com/web/ecx/security-advisory?segment=VC"}
  - {title: "Proxmox VE documentation", url: "https://pve.proxmox.com/pve-docs/"}
---

## VMware vSphere / VCF (Broadcom)

| Link | What it is for |
|---|---|
| [Broadcom TechDocs](https://techdocs.broadcom.com/) | vSphere, vCenter, vSAN, VCF documentation |
| [Broadcom Compatibility Guide](https://compatibilityguide.broadcom.com/) | Is my server, NIC, HBA, driver and firmware supported on this ESXi version? |
| [Interoperability matrix](https://interopmatrix.broadcom.com/) | Which vCenter, ESXi and other product versions work together, and upgrade order |
| [VMware security advisories (VCF)](https://support.broadcom.com/web/ecx/security-advisory?segment=VC) | VMSA list, readable without login |
| [Broadcom knowledge base](https://knowledge.broadcom.com/) | KB articles (ex kb.vmware.com) |
| [PowerCLI](https://developer.broadcom.com/powercli) | PowerShell for vSphere, see the [PowerCLI cheat sheet](../commands/powercli.html) |

## Proxmox VE

| Link | What it is for |
|---|---|
| [Proxmox VE documentation](https://pve.proxmox.com/pve-docs/) | Admin guide: clusters, storage, Ceph, HA, firewall, backup |
| [Roadmap and release notes](https://pve.proxmox.com/wiki/Roadmap) | What changed in each version, known issues |
| [Migrate to Proxmox VE](https://pve.proxmox.com/wiki/Migrate_to_Proxmox_VE) | Import wizard for ESXi VMs, and the manual methods |
| [Proxmox Backup Server docs](https://pbs.proxmox.com/docs/) | Deduplicated backup for Proxmox VMs and containers |
| [Downloads](https://www.proxmox.com/en/downloads) | ISO images, checksums |

## KVM, QEMU, libvirt, Ubuntu

| Link | What it is for |
|---|---|
| [libvirt documentation](https://libvirt.org/docs.html) | `virsh`, XML domain format, storage pools, networks |
| [QEMU documentation](https://www.qemu.org/docs/master/) | The emulator / virtualizer behind KVM |
| [Ubuntu Server documentation](https://ubuntu.com/server/docs/) | KVM, LXD, networking and storage on Ubuntu |
| [Ubuntu security notices](https://ubuntu.com/security/notices) | USN advisories for Ubuntu packages |

## Red Hat OpenShift Virtualization

| Link | What it is for |
|---|---|
| [OpenShift Virtualization](https://www.redhat.com/en/technologies/cloud-computing/openshift/virtualization) | Run VMs next to containers on OpenShift |
| [Migrate VMware VMs to OpenShift](https://www.redhat.com/en/technologies/cloud-computing/openshift/migrate-vmware-to-openshift-virtualization) | Overview of the migration path |
| [Migration Toolkit for Virtualization docs](https://docs.redhat.com/en/documentation/migration_toolkit_for_virtualization/) | Cold and warm migration from vSphere, OpenStack, OVA |
| [KubeVirt](https://kubevirt.io/) | The open-source project OpenShift Virtualization is built on |

## Microsoft Hyper-V

| Link | What it is for |
|---|---|
| [Hyper-V documentation](https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/hyper-v-overview) | Hyper-V on Windows Server, clustering, replicas |

See also: [Virtualization platforms compared](../learn/virtualization-platforms.html).
