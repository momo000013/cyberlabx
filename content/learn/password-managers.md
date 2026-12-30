---
title: "Password managers compared"
summary: "Proton Pass, Bitwarden, 1Password, KeePassXC and Passwordstate: where the vault lives, who holds the key, what suits a person, a family, a team or an IT department, and how to roll one out."
tldr: "A well-chosen password manager beats memory, browser notes and spreadsheets. Proton Pass and Bitwarden suit most people, KeePassXC suits those who want no cloud, Bitwarden, 1Password or Passwordstate suit teams. Long master passphrase, MFA, tested recovery."
verified: 2026-12-30
sources:
  - {title: "Proton · Proton Pass security", url: "https://proton.me/pass/security"}
  - {title: "Proton · Proton Pass security model", url: "https://proton.me/blog/proton-pass-security-model"}
  - {title: "Bitwarden · Security whitepaper", url: "https://bitwarden.com/help/bitwarden-security-white-paper/"}
  - {title: "Bitwarden · Encryption used", url: "https://bitwarden.com/help/what-encryption-is-used/"}
  - {title: "Bitwarden · Enterprise feature list", url: "https://bitwarden.com/help/enterprise-feature-list/"}
  - {title: "1Password · About the security model", url: "https://support.1password.com/1password-security/"}
  - {title: "1Password · Secret Key", url: "https://support.1password.com/secret-key-security/"}
  - {title: "KeePassXC · User guide", url: "https://keepassxc.org/docs/KeePassXC_UserGuide"}
  - {title: "Click Studios · Passwordstate", url: "https://www.clickstudios.com.au/"}
  - {title: "Click Studios · Passwordstate security advisories", url: "https://www.clickstudios.com.au/advisories"}
  - {title: "The Hacker News · Passwordstate update and the 2021 supply chain breach", url: "https://thehackernews.com/2025/08/click-studios-patches-passwordstate.html"}
  - {title: "NCSC Switzerland · Manage your passwords securely", url: "https://ncsc.admin.ch/ncsc/en/home/aktuell/im-fokus/2023/ks-passwortmanagement.html"}
---

![how an end-to-end encrypted vault works](../img/password-vault.svg)

With end-to-end encryption, the vault is encrypted **on your device**. The provider stores a file it cannot read. The other side of the coin: if you lose the master password and every recovery method, nobody can open it for you.

## Comparison

| | Vault location | Encryption, as documented | Open source | Good for |
|---|---|---|---|---|
| **Proton Pass** | Proton cloud (Swiss company) | All fields, web addresses included, AES-256-GCM | Apps, with published audits | People, families, small teams, Proton Mail users |
| **Bitwarden** | Bitwarden cloud **or your own server** | AES-256, key from PBKDF2 or Argon2id | Yes | People, teams, companies that want to self-host |
| **1Password** | 1Password cloud | Account password **plus** a 128-bit Secret Key | No | Families and companies |
| **KeePassXC** | **A file you keep** (`.kdbx`) | Argon2 recommended for the key, optional key file or YubiKey | Yes | One person, offline use, administrators |
| **Passwordstate** | **Your own web server and SQL Server** | See the vendor's documentation | No | IT departments, shared and privileged accounts |

Prices and plan limits change often: check the vendor's page.

<div class="callout"><b>Our choice.</b> CyberLabX trusts Proton. It is a preference, not a ranking: this page has no sponsored or affiliate link, and the other products here are serious choices too.</div>

## Each one in short

### Proton Pass

- Encrypts user names, web addresses and notes as well as passwords.
- Creates **hide-my-email aliases**: one address per site, so a leak does not reveal the real one.
- Stores passkeys and app codes, and warns about weak or leaked passwords.
- Same account as Proton Mail. Convenient, but **one account then opens both**: protect it with a long passphrase and a security key, and read the recovery part of [Secure email](secure-email.html).

### Bitwarden

- The only cloud product in this table that you can also **host yourself**, even without Internet access.
- For companies: policies, single sign-on, directory sync, event logs for a SIEM, account recovery by designated administrators.
- Emergency access: a trusted contact can ask for access to your vault (paid plan).
- Self-hosting means that updates, backups and exposure become your job.

### 1Password

- The **Secret Key** is created on your device and mixed with the account password. Data stolen from the servers cannot be attacked by guessing the password alone.
- You need it for each new device: print the **Emergency Kit** and store it safely.

### KeePass and KeePassXC

- No account and no server: one encrypted file. KeePassXC runs on Windows, macOS and Linux and uses the same `.kdbx` format as KeePass.
- The file may be stored in a cloud folder because it is always encrypted. Choose a service that keeps previous versions.
- The key file does **not** belong in the same folder as the database.
- Not made for many people editing at once.

### Passwordstate

- Installed on your own servers, also in isolated networks. Integrates with Active Directory and Entra ID, with password resets, auditing and an optional high-availability module. The vendor offers a free edition for up to five users.
- **Patch it quickly.** On 28 September 2026 the vendor listed five vulnerabilities, four of them rated high and including authentication bypasses, fixed in **build 10142**. In 2021, attackers also hijacked its update mechanism.
- Never expose it to the Internet, restrict it to an administration network, and send its logs to the SIEM.

## Which one?

:::cards
## One person or a family
Simple, with aliases — Proton Pass
Simple, open source, self-hosting possible — Bitwarden
No cloud at all — KeePassXC
## A small company
Little IT time — Bitwarden, 1Password or Proton Pass, business plan
Data must stay in-house — Bitwarden self-hosted
## An IT department
Shared admin accounts, resets, audit — Passwordstate or a PAM product
Windows local admins — Windows LAPS, not a vault
Service accounts — gMSA, not a vault
:::

## And the browser's built-in manager?

Better than reusing passwords. It is tied to the browser profile, though, and offers little for sharing or auditing. Password-stealing malware often targets it. In a company, disable it once the real vault is in place: see [Edge and Chrome hardening](../harden/browser-hardening.html).

## Set it up in 30 minutes

1. Create the vault with a **passphrase of 6 random words**, used nowhere else.
2. Turn on MFA, ideally [two security keys](mfa-methods.html).
3. Print the recovery phrase, code or kit. Store it offline.
4. Install the browser extension and the phone app from the vendor's own site or the official store.
5. Import the browser passwords, then **delete the CSV file and empty the recycle bin**: it is in clear text.
6. Change the important passwords first: mailbox, bank, cloud, social media.
7. Set automatic locking after a few minutes.
8. **Test the recovery** before you need it.

## Roll it out in a company

- One shared vault per team, access through groups, no personal vault for shared accounts.
- Keep the emergency accounts outside too, in a sealed envelope in a safe: the vault may be down on the day you need them.
- When someone leaves: remove the access **and change the shared passwords they knew**.
- Back up a self-hosted vault, including its encryption keys, and test the restore.
- Send sign-ins, exports and permission changes to the SIEM.

## Pitfalls

- Autofill that does **not** offer the password is a warning: the address may be a fake. Do not copy and paste it anyway.
- Browser extensions can be attacked through clickjacking. Keep them up to date and prefer filling on click to filling on page load.
- A vault left unlocked on an infected computer can be read by the malware.
- A vault with no tested recovery is one forgotten passphrase away from being lost.

## Related

- [Passwords and passphrases](passwords-passphrases.html), [MFA methods compared](mfa-methods.html), [Windows LAPS](windows-laps.html), [Credentials in scripts](../harden/script-credentials.html).
