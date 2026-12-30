---
title: "MFA methods compared"
summary: "SMS, app codes, push, passkeys and FIDO2 security keys: what each one stops, what still gets through, which to choose for users and administrators, and how not to lock yourself out."
tldr: "Any MFA is better than none. Passkeys and FIDO2 security keys are the ones that resist phishing: use them for administrators, e-mail and the password manager first. Then app codes or push with number matching. SMS only when nothing else exists."
verified: 2026-12-30
sources:
  - {title: "NIST SP 800-63B-4 · Authenticators", url: "https://pages.nist.gov/800-63-4/sp800-63b/authenticators"}
  - {title: "CISA · Implementing Phishing-Resistant MFA (PDF)", url: "https://www.cisa.gov/sites/default/files/publications/fact-sheet-implementing-phishing-resistant-mfa-508c.pdf"}
  - {title: "CISA · Implementing Number Matching in MFA Applications (PDF)", url: "https://www.cisa.gov/sites/default/files/publications/fact-sheet-implement-number-matching-in-mfa-applications-508c.pdf"}
  - {title: "Microsoft Learn · Passkeys (FIDO2) in Entra ID", url: "https://learn.microsoft.com/en-us/entra/identity/authentication/concept-authentication-passkeys-fido2"}
  - {title: "Microsoft Learn · Conditional Access authentication strengths", url: "https://learn.microsoft.com/en-us/entra/identity/authentication/concept-authentication-strengths"}
  - {title: "KeePassXC · User guide (TOTP)", url: "https://keepassxc.org/docs/KeePassXC_UserGuide"}
---

![why a passkey stops phishing](../img/mfa-phishing.svg)

## Comparison

| Method | Stops a stolen password | Stops a fake sign-in page | Main weakness |
|---|---|---|---|
| SMS or voice code | Yes | **No** | SIM swap, interception, needs mobile coverage |
| App code (TOTP) | Yes | **No** | The code can be typed into a fake page and relayed |
| Push, simple "Approve" | Yes | **No** | Push bombing: the tired user taps Approve |
| Push with number matching | Yes | **No** | Can still be relayed in real time |
| **Synced passkey** | Yes | **Yes** | As safe as the account that syncs it |
| **FIDO2 security key** | Yes | **Yes** | Can be lost: register two |

## Why passkeys resist phishing

A passkey is a key pair. The site keeps the public key and your device keeps the private key. The browser only uses the passkey on the site where it was created, so a look-alike address gets nothing, even when the user is fooled.

| | Device-bound passkey | Synced passkey |
|---|---|---|
| Private key | Never leaves one device or security key | Encrypted, then synced by a provider |
| Examples | FIDO2 security key, Microsoft Authenticator | iCloud Keychain, Google Password Manager, several password managers |
| Lost device | Needs a second key | Comes back with the provider account |
| Best for | Administrators, sensitive access | Everybody else |

NIST requires a non-exportable key at its highest level (AAL3), so a synced passkey does not qualify there.

## What to choose

:::cards
## Administrators
First choice — two FIDO2 security keys, one stored in a safe
Enforce — Phishing-resistant MFA strength in Conditional Access
## Users
First choice — passkey on the phone or computer
Second choice — app code, or push with number matching
Last resort — SMS, better than nothing
## Turn it on first for
Main mailbox — it resets the other accounts
Password manager — it holds the other accounts
Bank, cloud, domain registrar, social media — high damage if stolen
:::

In Entra ID, the built-in **Phishing-resistant MFA** strength accepts FIDO2 security keys, Windows Hello for Business or a platform credential, and multifactor certificate authentication. App codes, SMS and Authenticator phone sign-in do not satisfy it.

## App codes: in the password manager or apart?

Most password managers can also store the TOTP secret. It is convenient, but the password and the second factor are then in the same place. The KeePassXC guide itself advises a separate database.

A sensible compromise: ordinary sites in the password manager; the mailbox, the password manager itself and administrator accounts in a separate app or on a security key.

## Do not lock yourself out

1. Register **two** methods, or two keys, on every important account.
2. Print the recovery codes and store them offline.
3. Before you change phone, move the authenticator app and test a sign-in.
4. In a company, keep two emergency accounts and test them: see the [Microsoft 365 baseline](../harden/m365-baseline.html).

## Pitfalls

- An approval request you did not start means **someone has your password**. Refuse, change the password, report it.
- Nobody from support ever needs your code.
- MFA does not protect a session cookie stolen by malware on the computer.
- An account that keeps SMS as a fallback is only as strong as SMS. Remove the weak method once the strong one works.
- E-mail is not a second factor: NIST does not accept it as an out-of-band method.

## Related

- [Passwords and passphrases](passwords-passphrases.html), [Password managers compared](password-managers.html), [Identity and access management](iam.html).
- Script [Get-ClxM365MfaStatus](../scripts/get-clxm365mfastatus.html): who has registered MFA in a tenant.
