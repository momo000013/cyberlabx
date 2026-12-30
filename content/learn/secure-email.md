---
title: "Secure email with Proton Mail, PGP and S/MIME"
summary: "What TLS, zero-access and end-to-end encryption protect, what Proton Mail encrypts and what it does not, how to write securely to someone outside, account recovery, custom domains, and the alternatives."
tldr: "Ordinary email is encrypted on the way, but both providers can read it. Between two Proton Mail users the body and attachments are end-to-end encrypted. To anyone else, use a password-protected email or PGP. The subject line and the addresses are never end-to-end encrypted."
verified: 2026-12-30
sources:
  - {title: "Proton · How Proton Mail messages are encrypted", url: "https://proton.me/support/proton-mail-encryption-explained"}
  - {title: "Proton · Does Proton Mail encrypt email subjects?", url: "https://proton.me/support/does-protonmail-encrypt-email-subjects"}
  - {title: "Proton · Password-protected emails", url: "https://proton.me/support/password-protected-emails"}
  - {title: "Proton · Open a password-protected email", url: "https://proton.me/support/open-password-protected-emails"}
  - {title: "Proton · Account recovery explained", url: "https://proton.me/support/set-account-recovery-methods"}
  - {title: "Proton · SPF, DKIM and DMARC for custom domains", url: "https://proton.me/support/anti-spoofing-custom-domain"}
  - {title: "RFC 9580 · OpenPGP", url: "https://www.rfc-editor.org/rfc/rfc9580"}
  - {title: "RFC 8551 · S/MIME 4.0", url: "https://www.rfc-editor.org/rfc/rfc8551"}
---

![three levels of email encryption](../img/email-encryption.svg)

## Three words that are often mixed up

| | Protects against | Who can still read the message |
|---|---|---|
| **TLS** in transit | Someone listening on the network | The sender's and the recipient's providers |
| **Zero-access** storage | A stolen or seized mail server | You, and whoever handled the message before it was encrypted |
| **End-to-end** | Both providers as well | Only the sender and the recipient |

[SPF, DKIM and DMARC](spf-dkim-dmarc.html) are something else: they show that a message really comes from the domain. They encrypt nothing.

## What Proton Mail encrypts

| Message | On the way | Body and attachments end-to-end? |
|---|---|---|
| Proton Mail to Proton Mail | End-to-end | **Yes**, automatic |
| Proton Mail to another provider | TLS, if the other server supports it | **No**, unless password-protected or PGP |
| Another provider to Proton Mail | TLS | **No**: stored encrypted at Proton, but the sender's provider may keep a copy |
| Password-protected email, and its reply | End-to-end | **Yes** |

**Never end-to-end encrypted:** the subject line and the sender and recipient addresses. Proton states that it can hand over subject lines when served with a valid Swiss court order. Write "Document" in the subject, not "Diagnosis of Mr X".

## Write securely to someone without Proton Mail

1. Write the message in Proton Mail and click the **lock icon** (External encryption).
2. Choose a password. The hint is optional, and must not give the password away.
3. Send the password **by another channel**: phone, Signal, in person. Never in a second e-mail.
4. The recipient opens the message in the browser and can reply securely, up to five times.

It expires after 28 days by default: the recipient must save what they need to keep. The feature is included in the free plan.

## Protect the Proton account

Your password also decrypts your data. **Resetting it by e-mail or SMS gives you the account back, but not the old messages.**

| Method | Resets the password | Recovers the data |
|---|---|---|
| **Recovery phrase** (12 words) | Yes | Yes |
| Reset from a session still signed in | Yes | Yes |
| E-mail or phone | Yes | No |
| Recovery file, device backup, trusted contacts | No | Yes |

- Print the recovery phrase and store it offline. Add one password reset method and one data recovery method.
- Turn on [MFA](mfa-methods.html) and keep its recovery codes offline too.
- In a company, members managed by the organisation go through their administrator instead.

## With your own domain

Proton Mail accepts custom domains on paid plans. The settings page gives the DNS records to create.

```text extract
; SPF for a domain that sends only through Proton Mail.
; Copy the DKIM and verification records from your own Proton settings page.
cyberlabx.lab.          TXT  "v=spf1 include:_spf.protonmail.ch ~all"
_dmarc.cyberlabx.lab.   TXT  "v=DMARC1; p=none; rua=mailto:dmarc-reports@cyberlabx.lab"
```

A domain has **one** SPF record: add the `include` to the existing one instead of creating a second. Then follow the [DMARC rollout plan](spf-dkim-dmarc.html) up to `p=reject`, and check the result with the [email security checker](../tools/email-security-check.html).

## Alternatives

| Solution | Strong point | Limit |
|---|---|---|
| **OpenPGP** (Thunderbird, GnuPG, Proton Mail) | Open standard, no central provider | Both people must manage keys |
| **S/MIME** (Outlook, Apple Mail) | Built into company mail clients, signature and encryption | Needs a certificate per person |
| **Tuta** | Another end-to-end encrypted mail service | Uses its own encryption, not OpenPGP |
| **Encrypted file or portal** | Works with any recipient | The password still needs another channel |

For a company already on Exchange or Microsoft 365, S/MIME or the encryption built into the platform is often easier than changing mail provider.

## Pitfalls

- "I use Proton Mail" does not make a message to another provider end-to-end encrypted.
- Encryption does not stop phishing: a malicious message can be perfectly encrypted.
- Forwarding to another mailbox leaves a readable copy there.
- An unlocked phone shows everything. Lock the mail app.
- E-mail is not an archive for secrets. Send passwords through a [password manager](password-managers.html).

## Related

- [How e-mail travels](mail-flow.html), [SPF, DKIM and DMARC](spf-dkim-dmarc.html), [Analyse a suspicious email](../harden/phishing-analysis.html).
- [Passwords and passphrases](passwords-passphrases.html), [MFA methods compared](mfa-methods.html).
