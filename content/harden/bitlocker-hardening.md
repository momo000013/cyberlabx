---
title: "BitLocker: TPM, PIN and recovery"
summary: "Choose between TPM only and TPM with PIN, understand what TPM sniffing changes, set the right BitLocker policies, handle sleep and hibernation, and check that the Windows Recovery Environment is patched."
tldr: "TPM only protects against a lost laptop in ordinary hands. For admins and sensitive data, add a startup PIN, replace sleep with hibernation, and patch the Windows Recovery Environment too. A PIN does not help if the attacker knows it."
verified: 2026-12-24
attack: [T1200]
sources:
  - {title: "SCRT blog · Privilege escalation through TPM sniffing when BitLocker PIN is enabled (Julien Oberson, 28 Oct 2024)", url: "https://blog.scrt.ch/2024/10/28/privilege-escalation-through-tpm-sniffing-when-bitlocker-pin-is-enabled/"}
  - {title: "SCRT blog · CVE-2022-41099: analysis of a BitLocker Drive Encryption bypass (Clément Labro, 14 Aug 2023)", url: "https://blog.scrt.ch/2023/08/14/cve-2022-41099-analysis-of-a-bitlocker-drive-encryption-bypass/"}
  - {title: "Microsoft Learn · BitLocker countermeasures", url: "https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/countermeasures"}
  - {title: "Microsoft Learn · Configure BitLocker", url: "https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/configure"}
  - {title: "Microsoft Learn · manage-bde protectors", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/manage-bde-protectors"}
---

## Which protection for whom

| Mode | At startup | Good for |
|---|---|---|
| TPM only (default) | Nothing to type | Ordinary users, attacker with little time or skill |
| TPM + PIN | PIN before Windows loads | Admin workstations, sensitive data, travel |
| TPM + startup key | USB key | Special cases: a key left in the bag protects nothing |
| TPM + PIN + startup key | Both | Very high needs |

## What TPM sniffing changes

On many laptops the TPM is a **separate chip** on the motherboard. With TPM only, it hands over the key material at every start, and someone who opens the case can listen to that exchange with cheap hardware.

With a **PIN**, the TPM answers only after the right PIN, so a thief gets nothing. One case remains, shown by SCRT: a person who **knows the PIN**, such as the laptop's own user, can still recover the key by listening, then change the disk offline and become administrator. The PIN protects against theft, not against a dishonest user.

## Recommended settings

GPO path: `Computer Configuration\Administrative Templates\Windows Components\BitLocker Drive Encryption`, then `Operating System Drives` for the startup settings.

| Setting | Value |
|---|---|
| Require additional authentication at startup | Enabled, TPM startup PIN required for the target group |
| Allow enhanced PINs for startup | Enabled: letters and symbols, not only digits |
| Configure minimum PIN length for startup | Set your own minimum: the default is short |
| Choose how BitLocker-protected operating system drives can be recovered | Enabled, recovery information saved to AD DS **before** encryption |
| Disable new DMA devices when this computer is locked | Enabled |
| Allow standby states (S1-S3) when sleeping, on battery and plugged in (`System\Power Management\Sleep Settings`) | Disabled for TPM + PIN machines |

Why standby matters: in sleep, the keys stay in memory and no PIN is asked on wake-up. Hibernation locks the drive again.

In the firmware: Secure Boot on, a setup password, and chassis intrusion detection where the model offers it. When you buy, ask whether the TPM is a separate chip or built into the processor firmware.

## Commands

:::cards
## Read the state
Get-BitLockerVolume | Select-Object MountPoint, VolumeStatus, ProtectionStatus, EncryptionMethod — every volume
(Get-BitLockerVolume -MountPoint C:).KeyProtector | Select-Object KeyProtectorType — Tpm, TpmPin, RecoveryPassword
manage-bde -status C: — same information without PowerShell
Get-Tpm — TPM present and ready
Confirm-SecureBootUEFI — True when Secure Boot is on
reagentc /info — Windows Recovery Environment: state and location
## Add a PIN (changes the system)
manage-bde -protectors -add C: -tpmandpin — asks for the new PIN
:::

After adding the PIN, check the list of protectors: a remaining `Tpm` protector would still start the machine without a PIN.

## Do not forget the recovery environment

The Windows Recovery Environment (WinRE) lives on its own partition, and an old copy can be the weak point. **CVE-2022-41099** is the example: installing the monthly update on Windows was not enough, WinRE had to be updated separately. With a PIN configured, an attacker also needs the PIN.

1. Run `reagentc /info` and note whether WinRE is enabled.
2. Update WinRE with the script from Microsoft's article **KB5025175**, or with the Safe OS Dynamic Update for your build.
3. Check that WinRE is enabled again afterwards. A recovery partition that is too small makes the update fail.
4. Update your deployment image, otherwise every new machine starts with the old WinRE.

## Pitfalls

- Test the recovery process before the rollout: find one recovery key in AD or Entra ID for a real machine.
- Suspend BitLocker before a firmware update, and confirm that protection is back on afterwards.
- Tablets without a keyboard need the policy that allows preboot input, or the PIN cannot be typed.
- Do not note the PIN on the laptop, and tell users never to share it: anyone who has it can start the machine.

## Related scripts and tools

- [USB device control](usb-device-control.html): the other half of physical protection.
- [Privileged access workstations](privileged-access-workstations.html).
- Script [Test-ClxSecureBootCertificates](../scripts/test-clxsecurebootcertificates.html).

## Credit

Topic inspired by research published on the SCRT blog by [Julien Oberson](https://blog.scrt.ch/2024/10/28/privilege-escalation-through-tpm-sniffing-when-bitlocker-pin-is-enabled/) and [Clément Labro](https://blog.scrt.ch/2023/08/14/cve-2022-41099-analysis-of-a-bitlocker-drive-encryption-bypass/). Read the originals for the full analysis.
