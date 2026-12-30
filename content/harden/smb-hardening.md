---
title: "SMB hardening: signing, encryption, SMBv1"
summary: "Harden Windows file sharing: require SMB signing, encrypt sensitive shares, audit then remove SMBv1, block guest logons and NTLM where possible, and limit who can reach TCP 445."
tldr: "Audit first, then remove SMBv1, require signing and encrypt sensitive shares. Block TCP 445 at the internet edge and between workstations. Defaults differ between Windows 11 24H2, Server 2025 and older versions: check each host."
verified: 2026-12-23
attack: [T1021.002, T1557.001, T1210]
sources:
  - {title: "Microsoft Learn · Control SMB signing behavior", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-signing"}
  - {title: "Microsoft Learn · SMB security enhancements", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-security"}
  - {title: "Microsoft Learn · Detect, enable and disable SMBv1, SMBv2 and SMBv3", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/troubleshoot/detect-enable-and-disable-smbv1-v2-v3"}
  - {title: "Microsoft Learn · Insecure guest logons in SMB2 and SMB3", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/enable-insecure-guest-logons-smb2-and-smb3"}
  - {title: "Microsoft Learn · Block NTLM connections on SMB", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-ntlm-blocking"}
  - {title: "Microsoft Learn · SMB authentication rate limiter", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/configure-smb-authentication-rate-limiter"}
  - {title: "Microsoft Learn · Secure SMB traffic in Windows Server", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-secure-traffic"}
  - {title: "Microsoft Learn · SMB signing overview", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-signing-overview"}
  - {title: "Microsoft Learn · SMB security hardening", url: "https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-security-hardening"}
---

## Before you start

- You need: local administrator rights on the servers, Group Policy rights for a domain-wide rollout, and a list of non-Windows devices that use file shares (scanners, NAS, appliances).
- Good to know: the `Get-` commands below only read. Requiring signing or encryption, and removing SMBv1, can cut off old devices.

## Signing: what is already on

| System | Signing required by default |
|---|---|
| Windows 11 24H2 Enterprise, Pro, Education | Inbound and outbound |
| Windows Server 2025 | Outbound only |
| Windows 11 24H2 Home | Neither |
| Domain controllers | Yes |

To require it everywhere, use the Group Policy settings under `Computer Configuration\Windows Settings\Security Settings\Local Policies\Security Options`: **Microsoft network client: Digitally sign communications (always)** and **Microsoft network server: Digitally sign communications (always)**. For SMB 2 and later, only the "require" setting matters. Requiring signing also breaks guest access.

## Plan the rollout

1. **Audit SMBv1**: `Set-SmbServerConfiguration -AuditSmb1Access $true`, then look for event 3000 in `Microsoft-Windows-SMBServer\Audit` for a few weeks.
2. **Audit signing and encryption support** (Windows 11 24H2 and Server 2025): the `-AuditClientDoesNotSupport...` settings of `Set-SmbServerConfiguration` and the `-AuditServerDoesNotSupport...` settings of `Set-SmbClientConfiguration`.
3. **Remove SMBv1** once nothing uses it.
4. **Require signing**, then encrypt the shares that hold sensitive data.
5. **Restrict the network**: firewall rules on port 445.

## Commands

:::cards
## Read the current state
Get-SmbServerConfiguration | Format-List EnableSMB1Protocol, RequireSecuritySignature, EncryptData, RejectUnencryptedAccess — server side
Get-SmbClientConfiguration | Format-List RequireSecuritySignature, RequireEncryption, BlockNTLM, EnableInsecureGuestLogons — client side
Get-WindowsOptionalFeature -Online -FeatureName SMB1Protocol — is SMBv1 installed (client)
Get-SmbServerConfiguration | Select-Object InvalidAuthenticationDelayTimeInMs — authentication rate limiter
## SMBv1 (changes the system)
Set-SmbServerConfiguration -EnableSMB1Protocol $false — stop serving SMBv1
Disable-WindowsOptionalFeature -Online -FeatureName SMB1Protocol — remove it from a client (restart)
## Encryption (changes the system)
Set-SmbShare -Name Finance -EncryptData $true — encrypt one share
Set-SmbServerConfiguration -EncryptData $true — encrypt every share of the server
New-SmbMapping -LocalPath X: -RemotePath \\CLX-FS01\Finance -RequirePrivacy $true — require encryption for one mapping
:::

With `RejectUnencryptedAccess` left at its default (`$true`), only clients that can encrypt (SMB 3.x) reach an encrypted share.

## Newer protections

| Feature | Where | How |
|---|---|---|
| Insecure guest logons | Blocked by default on recent Windows | Keep GPO **Enable insecure guest logons** (`Network\Lanman Workstation`) disabled |
| Require encryption (client) | Windows 11 24H2, Server 2025 | GPO **Require encryption** under `Network\Lanman Workstation` |
| Block NTLM over SMB | Windows 11 24H2, Server 2025 clients | GPO **Block NTLM (LM, NTLM, NTLMv2)** plus a server exception list, or `NET USE \\server\share /BLOCKNTLM` |
| Authentication rate limiter | On by default since 24H2 and Server 2025 | Delay after a failed NTLM or local Kerberos attempt, 2000 ms by default |

NTLM blocking needs Kerberos to work to the target server: audit NTLM first.

Events worth forwarding for guest access: `3023` (SMBServer/Security, a client logged on as guest) and `31017` (SmbClient/Security, a guest logon was rejected).

## Firewall

- Block TCP 445 inbound from the internet and outbound to the internet at the company firewall.
- Workstations that share nothing do not need inbound **File and Printer Sharing (SMB-In)**. Do not apply that block to domain controllers or file servers: scope their rules by source address and profile.
- NetBIOS ports 137 to 139 are only needed for SMBv1.

## Pitfalls

- Do not turn signing off to make an old device work: update or replace the device, or isolate it.
- Encryption costs more CPU than signing and locks out clients that cannot encrypt: start share by share.
- Do not stop the **Server** service on domain controllers or file servers, or the **Workstation** service on domain members.

## Related scripts and tools

- Script [Get-ClxSmbShareAudit](../scripts/get-clxsmbshareaudit.html): shares, permissions, open sessions.
- Script [Get-ClxNtlmUsage](../scripts/get-clxntlmusage.html): who still authenticates with NTLM.
- [Windows Server security baseline](windows-server-baseline.html) and [Ransomware: first 24 hours](ransomware-response.html).
