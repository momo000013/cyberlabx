---
title: "ESXi and vCenter hardening"
summary: "Protect VMware hosts and vCenter: isolated management network, lockdown mode, SSH and shell off, account lockout, remote syslog, execInstalledOnly, Secure Boot and TPM, and patching."
tldr: "Put management interfaces on an isolated network, manage hosts through vCenter with SSH and shell off, enable lockdown mode, send logs away, turn on execInstalledOnly and Secure Boot, and patch from Broadcom advisories."
verified: 2026-12-23
attack: [T1021.004, T1486]
sources:
  - {title: "Broadcom TechDocs · General ESXi security recommendations", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/securing-esxi-hosts/general-security-recommendations.html"}
  - {title: "Broadcom TechDocs · Lockdown mode", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/securing-esxi-hosts/customizing-hosts-with-the-security-profile/lockdown-mode.html"}
  - {title: "Broadcom TechDocs · ESXi advanced system settings", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/securing-esxi-hosts/general-security-recommendations/advanced-system-settings.html"}
  - {title: "Broadcom TechDocs · ESXi passwords and account lockout", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/securing-esxi-hosts/general-security-recommendations/esxi-passwords-and-lockout.html"}
  - {title: "Broadcom TechDocs · ESXi syslog options", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/securing-esxi-hosts/managing-esxi-log-files/esxi-syslog-options.html"}
  - {title: "Broadcom KB 373898 · execInstalledOnly", url: "https://knowledge.broadcom.com/external/article/373898"}
  - {title: "Broadcom TechDocs · System design security controls", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vsphere/vsphere/8-0/vsphere-security/understanding-vsphere-hardening-and-compliance/understanding-vsphere-security-configuration-guide/system-design-security-controls.html"}
  - {title: "Broadcom TechDocs · vSphere 9.0 product support notes", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vcf/vcf-9-0-and-later/9-0/release-notes/vmware-cloud-foundation-90-release-notes/platform-product-support-notes/product-support-notes-vsphere.html"}
  - {title: "CISA · StopRansomware Guide", url: "https://www.cisa.gov/stopransomware/ransomware-guide"}
  - {title: "Broadcom TechDocs · VCF 5.2 security settings with PowerCLI", url: "https://techdocs.broadcom.com/us/en/vmware-cis/vcf/vcf-5-2-and-earlier/5-2/security-and-compliance-configuration-for-vmware-cloud-foundation-5-2/securing-esxi-hosts/configure-security-setting-using-powercli-1.html"}
  - {title: "Broadcom KB 317698 · Mitigation and threat hunting guidance", url: "https://knowledge.broadcom.com/external/article/317698/mitigation-and-threat-hunting-guidance-f.html"}
  - {title: "Broadcom Developer · ESXCLI commands", url: "https://developer.broadcom.com/xapis/esxcli-command-reference/latest/namespace/esxcli_system.html"}
  - {title: "Broadcom Developer · Get-VMHostService", url: "https://developer.broadcom.com/powercli/latest/vmware.vimautomation.core/commands/get-vmhostservice"}
  - {title: "Broadcom Developer · Get-AdvancedSetting", url: "https://developer.broadcom.com/powercli/latest/vmware.vimautomation.core/commands/get-advancedsetting/"}
---

## Before you start

- You need: vCenter administrator rights, console access to the hosts (iLO, iDRAC) and a maintenance window for settings that need a reboot.
- Good to know: ransomware groups target hypervisors, because one host holds many servers. The settings below follow the vSphere 8 documentation; VMware Cloud Foundation 9 changes some of them.

## Network and access

- Management interfaces of vCenter, hosts and server controllers on their own network, reachable only by administrators through a jump host or VPN.
- Think twice before making vSphere administration depend on the company directory: Broadcom's design controls advise isolating infrastructure authentication from central directories.
- Manage hosts through vCenter. Keep **SSH** and the **ESXi Shell** off except while troubleshooting.
- **Lockdown mode**: *normal* keeps the console (DCUI) for listed exception users, *strict* stops the console service. Plan exception users before enabling strict.

## Host settings

| Setting | Default | Suggested |
|---|---|---|
| `UserVars.ESXiShellTimeOut` (availability, seconds) | 0 (never) | 600 |
| `UserVars.ESXiShellInteractiveTimeOut` (idle) | 0 | 600 |
| `UserVars.DcuiTimeOut` | 600 | 600 |
| `Security.AccountLockFailures` | 5 | 3 to 5 |
| `Security.AccountUnlockTime` (seconds) | 900 | 900 or more |
| `Syslog.global.logHost` | not set | `ssl://syslog.cyberlabx.lab:1514` |

Also configure NTP with several time sources, so that logs can be compared.

## Only installed code, verified boot

- `execInstalledOnly` blocks binaries that were not installed as part of a package. It does **not** block scripts run by an interpreter such as Python. It is on by default in ESX 9.0.
- **Secure Boot** and **TPM 2.0** let the host verify what it boots and report it to vCenter. Before turning Secure Boot on an installed host, run the validation script:

```bash run
/usr/lib/vmware/secureboot/bin/secureBoot.py -c
```

```bash run
# Changes the host: needs a reboot
esxcli system settings kernel set -s execInstalledOnly -v TRUE
```

## Check (read-only)

:::cards
## On the host
esxcli system settings kernel list -o execinstalledonly — configured and runtime value
esxcli system settings encryption get — encryption mode and enforcement
esxcli system syslog config get — where logs go
esxcli system ntp get — time sources
esxcli system account list — local accounts
esxcli system permission list — who has which role
## With PowerCLI
Get-VMHostService -VMHost (Get-VMHost CLX-ESX01) — state of SSH and shell services
Get-AdvancedSetting -Entity (Get-VMHost CLX-ESX01) -Name UserVars.ESXiShellTimeOut — one advanced setting
:::

## Patch

- Subscribe to Broadcom security advisories (VMSA) and patch vCenter and hosts quickly: critical vCenter and ESXi flaws are published there.
- From version 9.0, Lifecycle Manager baselines are gone: move to image-based lifecycle management.
- Back up the vCenter configuration and keep backups of VMs where the hypervisor and its admins cannot delete them.

## Pitfalls

- Restart the SSH and shell services for a new timeout to apply.
- Strict lockdown with a lost vCenter leaves you very little access.
- Test hardening on one host: agents and backup tools sometimes rely on SSH.

## Related scripts and tools

- Script [Get-ClxOldSnapshots](../scripts/get-clxoldsnapshots.html) and [Get-ClxVcenterEvents](../scripts/get-clxvcenterevents.html).
- [VMware ESXi and vCenter](../learn/vmware-esxi-vcenter.html), [PowerCLI](../commands/powercli.html) and [ESXi purple screen](../troubleshoot/esxi-psod.html).
