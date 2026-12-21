---
title: "TLS and certificates"
summary: "How a TLS 1.3 handshake works, what is inside an X.509 certificate, the chain of trust, and the commands to inspect and test certificates."
tldr: "TLS encrypts traffic and proves the server's identity with a certificate signed by a trusted CA. Use TLS 1.2 and 1.3 only. Most outages come from expired certificates or a missing intermediate certificate."
verified: 2026-12-21
sources:
  - {title: "RFC 8446 · The Transport Layer Security (TLS) Protocol Version 1.3", url: "https://www.rfc-editor.org/rfc/rfc8446"}
  - {title: "RFC 5280 · X.509 Certificate and CRL Profile", url: "https://www.rfc-editor.org/rfc/rfc5280"}
  - {title: "RFC 8996 · Deprecating TLS 1.0 and TLS 1.1", url: "https://www.rfc-editor.org/rfc/rfc8996"}
  - {title: "Qualys SSL Labs · Server test", url: "https://www.ssllabs.com/ssltest/"}
  - {title: "OpenSSL · s_client manual", url: "https://docs.openssl.org/master/man1/openssl-s_client/"}
  - {title: "Microsoft Learn · TLS registry settings (SCHANNEL)", url: "https://learn.microsoft.com/en-us/windows-server/security/tls/tls-registry-settings"}
---

## The TLS 1.3 handshake, simplified

![tls13 diagram](../img/tls13.svg)


1. **ClientHello**: the client lists supported versions and cipher suites and sends its key share.
2. **ServerHello**: the server picks the suite and sends its key share. From here everything is encrypted.
3. The server sends its **certificate** and a signature proving it owns the private key.
4. The client **checks** the certificate: trusted CA, name matches, not expired, not revoked.
5. Both sides derive the session keys and exchange **Finished** messages. Application data flows.

TLS 1.3 needs one round trip; TLS 1.2 needed two. TLS 1.0 and 1.1 are deprecated (RFC 8996).

## Inside a certificate

| Field | Meaning |
|---|---|
| Subject / SAN | Names the certificate is valid for. Browsers only check the **SAN** list |
| Issuer | The CA that signed it |
| Validity | Not before / not after dates |
| Public key | The server's public key |
| Key usage / EKU | What it may be used for (server auth, client auth, code signing) |
| Signature | The CA's signature over all of the above |

**Chain of trust:** server certificate → intermediate CA → root CA (in the client's trust store). The server must send its **intermediate** certificate; forgetting it works in some browsers and fails in others.

## Commands

:::cards
## Inspect a server
openssl s_client -connect www.example.com:443 -servername www.example.com — handshake, chain, protocol
openssl s_client -connect mail.example.com:587 -starttls smtp — TLS on SMTP
## Inspect a file
openssl x509 -in cert.pem -noout -text — all fields
openssl x509 -in cert.pem -noout -enddate — expiry only
## Windows
certutil -verify -urlfetch cert.cer — chain and revocation check
Get-ChildItem Cert:\LocalMachine\My — machine certificates
:::

```bash run
echo | openssl s_client -connect www.example.com:443 -servername www.example.com 2>/dev/null | openssl x509 -noout -subject -issuer -enddate
```

## Windows: enable or disable protocol versions

Windows (SCHANNEL) reads one key per protocol and side:

```text extract
HKLM\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols\<protocol>\<Client|Server>
   Enabled            DWORD  1 = on, 0 = off
```

```powershell run
# Disable TLS 1.0 on the server side (reboot required). Test applications first: old clients will fail to connect.
$k = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecurityProviders\SCHANNEL\Protocols\TLS 1.0\Server'
New-Item $k -Force | Out-Null
New-ItemProperty $k -Name Enabled -Value 0 -PropertyType DWord -Force | Out-Null
```

Do the same for `TLS 1.1`. On Exchange, use the TLS settings check of HealthChecker instead of changing keys by hand: Exchange needs the .NET settings to match.

## Pitfalls

- **Expired certificates** cause most TLS incidents. Monitor expiry: [Get-ClxExpiringCertificates.ps1](../scripts/get-clxexpiringcertificates.html).
- Certificate lifetimes are getting shorter across the industry: automate renewal (ACME) wherever possible.
- A **wildcard** certificate on many servers means one stolen key exposes all of them.
- On Windows Server, protocols and ciphers are set in the registry (SCHANNEL). [IIS Crypto](https://www.nartac.com/Products/IISCrypto) makes it easy; reboot after changes.
