---
title: "ESXi purple screen (PSOD)"
summary: "What to do when an ESXi host crashes with a purple diagnostic screen: capture the screen, get the core dump, check drivers and firmware against the compatibility guide, and decide hardware or software."
tldr: "A PSOD is a kernel crash of ESXi. Take a photo or console screenshot before anything else, restart the host, collect the core dump and a support bundle. Most PSODs come from hardware (memory, CPU machine check) or a driver and firmware pair that does not match the compatibility guide."
verified: 2026-12-22
sources:
  - {title: "Broadcom · Interpreting an ESXi host purple diagnostic screen (KB 343033)", url: "https://knowledge.broadcom.com/external/article/343033"}
  - {title: "Broadcom Compatibility Guide", url: "https://compatibilityguide.broadcom.com/"}
  - {title: "Broadcom TechDocs · esxcli command reference", url: "https://developer.broadcom.com/xapis/esxcli-command-reference/latest/"}
  - {title: "Broadcom TechDocs · Collecting diagnostic information for VMware products", url: "https://knowledge.broadcom.com/external/article/313542"}
---

## Before you start

- You need: out-of-band access to the server (iDRAC, iLO, XClarity or similar) and SSH or the DCUI on the host after the restart.
- Good to know: the commands below only read, except the core dump configuration. VMs on the host stopped with the crash; if HA is on they restart on other hosts.

## Step 1: capture before you restart

- Take a screenshot from the out-of-band console, or a photo. The first lines give the error type (for example `#PF Exception 14`, `#MC Exception`, `LINT1/NMI`) and the module names on the backtrace.
- Check the hardware log of the out-of-band controller (memory, CPU, PCIe errors) at the same time stamp.

## Step 2: get the core dump

After the restart the host writes the dump into a file under `/var/core` (`vmkernel-zdump.*`).

:::cards
## Core dump
esxcli system coredump partition list — dump partitions and the active one
esxcli system coredump file list — dump files and the active one
esxcli system coredump network get — network dump collector settings
ls -lh /var/core — dumps written after the crash
## Support bundle
vm-support — create a support bundle in /var/tmp (includes logs and dumps)
## Versions
vmware -vl — ESXi version and build
esxcli software vib list — installed packages and drivers with versions
esxcli network nic list — NICs with their driver
esxcli storage core adapter list — storage adapters with their driver
:::

If no dump was written, configure an active dump target now so the next crash is captured.

## Step 3: hardware or software?

| Clue on the screen or in logs | Likely cause | Next step |
|---|---|---|
| `#MC Exception` (machine check) | CPU, memory or motherboard | Hardware vendor diagnostics, check DIMM errors in the server log |
| `LINT1` or `NMI` | Hardware sent a non-maskable interrupt | Server hardware log; vendor support |
| Backtrace shows a NIC or HBA driver module | Driver bug or driver and firmware mismatch | Check the pair in the compatibility guide, update both together |
| Same PSOD on several hosts after an update | Software bug in that build | Search the Broadcom knowledge base for the backtrace function names |
| PSOD on one host only, random | Faulty hardware | Run memory tests, swap DIMMs, open a hardware case |

## Driver and firmware check

1. Note the server model, the NIC and HBA models and their PCI IDs (`esxcli hardware pci list`).
2. In the Broadcom Compatibility Guide, find the supported driver and firmware versions for your exact ESXi build.
3. Compare with `esxcli software vib list` and the firmware shown by the vendor tool.
4. Update with the vendor add-on or the image profile, not by mixing single VIBs.

## Pitfalls

- Restarting before capturing the screen loses the only copy of the backtrace if no dump target is configured.
- Vendor custom images contain their own driver versions. A generic ESXi update can replace them with older inbox drivers.
- A host that crashed should go into maintenance mode until the cause is known, so DRS does not place VMs on it again.

## Related scripts and tools

- Script [Get-ClxEsxDriverFirmware](../scripts/get-clxesxdriverfirmware.html): NIC and HBA drivers and firmware on all hosts, ready to compare with the compatibility guide.
- Script [Get-ClxVcenterEvents](../scripts/get-clxvcenterevents.html): host disconnections and HA events around the crash.
- [VMware ESXi and vCenter](../learn/vmware-esxi-vcenter.html).
