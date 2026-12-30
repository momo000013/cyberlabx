---
title: "USB device control: stop Plug and Play attacks"
summary: "Limit which USB devices Windows installs: Group Policy allow and prevent rules by device class, layered evaluation, co-installers, RDP Plug and Play redirection, and how to roll it out without blocking keyboards."
tldr: "Plugging in a device can make Windows install a signed but vulnerable driver package. Patching alone does not remove that risk: prevent the device classes you do not need, allow the exceptions, and keep Plug and Play redirection off in RDP."
verified: 2026-12-24
attack: [T1091, T1200, T1052.001]
sources:
  - {title: "SCRT blog · A Practical Guide to Plug&Pwn for Pentesters and Defenders (Clément Labro, 6 Oct 2026)", url: "https://blog.scrt.ch/2026/10/06/a-practical-guide-to-plugpwn-for-pentesters-and-defenders/"}
  - {title: "Microsoft Learn · Manage Device Installation with Group Policy", url: "https://learn.microsoft.com/en-us/windows/client-management/client-tools/manage-device-installation-with-group-policy"}
  - {title: "Microsoft Learn · DeviceInstallation Policy CSP", url: "https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-deviceinstallation"}
  - {title: "Microsoft Learn · System-defined device setup classes", url: "https://learn.microsoft.com/en-us/windows-hardware/drivers/install/system-defined-device-setup-classes-available-to-vendors"}
  - {title: "Microsoft Learn · Removing co-installers from driver packages", url: "https://learn.microsoft.com/en-us/windows-hardware/drivers/develop/removing-coinstallers"}
---

## The risk

Windows picks a driver package from the identifiers a device announces. A small programmable USB board can announce any identifier, so an attacker at the USB port chooses which package gets installed. If that package contains an old vulnerable service, a locked workstation can be attacked without a logged-on user.

The driver is signed and comes from a normal source, so signature checks do not stop it. The useful control is deciding **which devices may be installed at all**.

## Before you start

- You need: Group Policy rights, a test OU, and one of each device model in use (docks, headsets, smart card readers, printers).
- Inventory first: a blocked dock or network adapter can cut a laptop off.

## Settings that matter

| Setting | Where | Value |
|---|---|---|
| Prevent installation of devices using drivers that match these device setup classes | Device Installation Restrictions | Enabled, with the class list below |
| Apply layered order of evaluation for Allow and Prevent device installation policies across all device match criteria | Same place | Enabled, so that a precise allow rule wins over a broad prevent rule |
| Allow installation of devices that match any of these device instance IDs | Same place | Your exceptions, the most precise level |
| Do not allow supported Plug and Play device redirection | Remote Desktop Session Host, Device and Resource Redirection | Enabled |

Path of the restrictions: `Computer Configuration\Administrative Templates\System\Device Installation\Device Installation Restrictions`.

Also disable **co-installers**, the extra programs some driver packages run during installation. No Group Policy setting exists for this: it is a registry value, shown in the commands below.

With layered evaluation, the order is: **device instance IDs, then device IDs, then setup class, then removable devices**. The most precise level is evaluated first.

## Device classes to review

| Class | GUID | Typical devices |
|---|---|---|
| USBDevice | `{88bae032-5a81-49f0-bc3d-a4ff138216d6}` | USB devices that belong to no other class |
| Ports | `{4d36e978-e325-11ce-bfc1-08002be10318}` | Serial adapters |
| Modem | `{4d36e96d-e325-11ce-bfc1-08002be10318}` | Modems |
| Net | `{4d36e972-e325-11ce-bfc1-08002be10318}` | Network adapters, many docks |
| Image | `{6bdd1fc6-810f-11d0-bec7-08002be2092f}` | Scanners, cameras |
| Printer | `{4d36e979-e325-11ce-bfc1-08002be10318}` | Printers |
| SCSIAdapter | `{4d36e97b-e325-11ce-bfc1-08002be10318}` | Storage controllers |
| SmartCardReader | `{50dd5230-ba8a-11d1-bf5d-0000f805f530}` | Smart card readers |
| Bluetooth | `{e0cbf06c-cd8b-4647-bb8a-263b43f0f974}` | Bluetooth adapters |

Leave **HIDClass** (keyboards, mice) and **Media** (headsets) open unless you manage them one by one.

## Roll it out

1. **Inventory** the devices in use and note their class and instance ID.
2. **Create the GPO** on a test OU: layered evaluation, prevent list, exceptions.
3. **Do not tick** "Also apply to matching devices that are already installed": internal devices could be blocked too.
4. **Test** a dock, a headset, a printer and a new keyboard on a freshly installed machine.
5. **Extend** by group of workstations, with a documented way to request an exception.

## Commands

:::cards
## Inventory (read-only)
Get-PnpDevice -PresentOnly | Where-Object InstanceId -like 'USB*' | Select-Object Class, FriendlyName, InstanceId — USB devices connected now
Get-PnpDevice -PresentOnly | Group-Object Class -NoElement | Sort-Object Count -Descending — classes in use
pnputil /enum-drivers — third-party driver packages in the driver store
:::

```powershell run
# Read-only: restrictions received by policy
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceInstall\Restrictions' -ErrorAction SilentlyContinue
# RDP Plug and Play redirection: 0 means allowed
Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services' -Name fDisablePNPRedir -ErrorAction SilentlyContinue
# Co-installers: 1 means disabled
Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer' -Name DisableCoInstallers -ErrorAction SilentlyContinue
```

```powershell run
# Changes the system: disable co-installers
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer' -Name DisableCoInstallers -Value 1 -Type DWord
```

## Pitfalls

- Disabling co-installers is a quick gain, not a full fix: the main installer of a package can still bring a vulnerable component.
- Some older devices need their co-installer to work: test before a wide rollout.
- An attacker who copies the identifiers of an allowed device passes the filter. Keep exceptions few and precise.
- An EDR may catch what comes next, but do not count on it as the only barrier.

## Related scripts and tools

- [Defender attack surface reduction rules](attack-surface-reduction.html): block untrusted processes that run from USB.
- [BitLocker: TPM, PIN and recovery](bitlocker-hardening.html): the other half of physical protection.
- [RDP hardening](rdp-hardening.html).

## Credit

Topic inspired by research published on the [SCRT blog](https://blog.scrt.ch/2026/10/06/a-practical-guide-to-plugpwn-for-pentesters-and-defenders/) by Clément Labro. Read the original for the full analysis and tests.
