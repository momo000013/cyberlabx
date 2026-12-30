---
title: "Passwords and passphrases"
summary: "What to recommend today: length before complexity, one password per account, no forced rotation, a blocklist of leaked passwords, how to build a passphrase, and what to set as an administrator."
tldr: "Use 15 characters or more, a different password for every account, kept in a password manager. Memorise only a few passphrases. Change a password when it may be compromised, not on a calendar. Add MFA everywhere."
verified: 2026-12-30
sources:
  - {title: "NIST SP 800-63B-4 · Authenticators (password requirements)", url: "https://pages.nist.gov/800-63-4/sp800-63b/authenticators"}
  - {title: "NCSC Switzerland · Protect your accounts", url: "https://ncsc.admin.ch/ncsc/en/home/infos-fuer/infos-private/aktuelle-themen/schuetzen-sie-ihre-konten.html"}
  - {title: "NCSC Switzerland · Protection for companies and authorities", url: "https://www.bacs.admin.ch/en/protection-companies-authorities"}
  - {title: "NCSC Switzerland · Protect your digital access (2025)", url: "https://www.ncsc.admin.ch/25w29-en"}
  - {title: "Microsoft Learn · Entra Password Protection for on-premises AD", url: "https://learn.microsoft.com/en-us/entra/identity/authentication/concept-password-ban-bad-on-premises"}
  - {title: "EFF · Dice-generated passphrases", url: "https://www.eff.org/dice"}
---

![from password to protected account](../img/password-order.svg)

## The rules that matter

| Do | Why |
|---|---|
| **A different password for every account** | One leaked site must not open the others (credential stuffing) |
| **Length first** | Each extra character or word multiplies the work of an attacker |
| **A password manager** | Nobody can remember a hundred long, unique passwords |
| **MFA on top** | A stolen password alone is then not enough |
| **Change it when it may be compromised** | Rotation on a calendar leads to `Summer2026!`, then `Autumn2026!` |

## How long?

| Source | Minimum |
|---|---|
| NIST SP 800-63B-4, password used alone | 15 characters |
| NIST SP 800-63B-4, password used only as part of MFA | 8 characters |
| NCSC Switzerland, advice to the public | 12 characters |

Our recommendation: **20 random characters** for everything the password manager types for you, and a **passphrase of 6 random words** for the few you type yourself.

## What NIST tells websites and IT teams

- Accept long passwords: at least 64 characters should be possible, with spaces and Unicode.
- **No composition rules** such as "one capital, one digit, one symbol".
- **No periodic change.** Force a change only when there is evidence of compromise.
- Check every new password against a **blocklist**: leaked, common and context words such as the company or product name.
- Allow password managers and autofill, and let people paste.
- No password hints visible to strangers, no "name of your first pet" questions.

Some older standards, contracts and insurers still ask for rotation or complexity. Check what applies to you before you change a policy.

## Build a passphrase

The words must be chosen **at random**, by dice or by a generator. A quote, a song line or a sentence about your life is guessable.

| Random words from a list of 7,776 | Entropy |
|---|---|
| 4 | about 52 bits |
| 5 | about 65 bits |
| 6 | about 78 bits |
| 7 | about 90 bits |

The EFF publishes a list made for five dice per word. To generate one on your own computer, use the [password and passphrase script](../scripts/new-clxpassword.html):

```powershell run
# Six random words from the EFF large word list, downloaded beforehand
.\New-ClxPassword.ps1 -Passphrase -Words 6 -WordList .\eff_large_wordlist.txt

# Five random passwords of 24 characters
.\New-ClxPassword.ps1 -Length 24 -Count 5
```

Never use a passphrase printed as an example on a web page, this one included.

## The few passwords to know by heart

1. The one that unlocks your computer.
2. The master password of your [password manager](password-managers.html).
3. The one of your main mailbox: it can reset almost all the others.

Write the recovery codes on paper and keep them in a safe place, away from the computer.

## For administrators

:::cards
## Policy
Minimum length — 15 or more where a password is used alone
Blocklist — Entra Password Protection, also for on-premises AD
Rotation — on compromise or when someone who knew the password leaves
## Accounts
Local administrators — unique and rotated by Windows LAPS
Services — gMSA, no human knows the password
Administrators — separate account, phishing-resistant MFA
## Never
Shared accounts in a spreadsheet — use a shared vault
Passwords by e-mail or chat — share the vault entry
Passwords in scripts — see the page on script credentials
:::

Entra Password Protection for AD checks a new password only on the domain controllers where its agent is installed. **Install the agent on all of them**, otherwise a weak password gets through on the others.

## Pitfalls

- A strong password used twice is a weak password.
- Replacing `a` with `@` and adding `1!` at the end is in every cracking rule set.
- An unexpected "your password expires today" e-mail is a classic phishing lure. Open the site yourself, never through the link.
- After a leak, also close the open sessions and check the recovery address, the forwarding rules and the registered MFA methods.

## Related

- [Password managers compared](password-managers.html), [MFA methods compared](mfa-methods.html), [Secure email](secure-email.html).
- [Windows LAPS](windows-laps.html) and [Credentials in scripts](../harden/script-credentials.html).
