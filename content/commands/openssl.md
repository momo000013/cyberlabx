---
title: "OpenSSL cheat sheet"
summary: "OpenSSL commands for admins: read and check certificates, create keys and CSRs with SANs, convert PEM, DER and PFX, test a TLS server, verify chains and compare a key with its certificate."
tldr: "Most certificate jobs are four commands: openssl x509 to read a certificate, openssl req to make a CSR, openssl pkcs12 to build or open a PFX, openssl s_client to test a live server. Keep private keys out of tickets and mail; protect PFX files with a strong password."
verified: 2026-12-22
sources:
  - {title: "OpenSSL · openssl-x509 manual", url: "https://docs.openssl.org/3.0/man1/openssl-x509/"}
  - {title: "OpenSSL · openssl-req manual", url: "https://docs.openssl.org/3.0/man1/openssl-req/"}
  - {title: "OpenSSL · openssl-pkcs12 manual", url: "https://docs.openssl.org/3.0/man1/openssl-pkcs12/"}
  - {title: "OpenSSL · openssl-s_client manual", url: "https://docs.openssl.org/3.0/man1/openssl-s_client/"}
  - {title: "OpenSSL · openssl-verify manual", url: "https://docs.openssl.org/3.0/man1/openssl-verify/"}
---

## Before you start

- You need: OpenSSL 3 (Linux packages, Git for Windows ships one, or `winget install ShiningLight.OpenSSL.Light`).
- Good to know: reading and testing change nothing. Commands that write a key or a PFX create files that contain secrets: store them with restricted rights.

## Commands

:::cards
## Read a certificate
openssl x509 -in cert.pem -noout -text — everything in the certificate
openssl x509 -in cert.pem -noout -subject -issuer -dates — subject, issuer, validity
openssl x509 -in cert.pem -noout -ext subjectAltName — the SAN names
openssl x509 -in cert.pem -noout -fingerprint -sha256 — SHA-256 fingerprint
openssl x509 -in cert.pem -noout -checkend 2592000 — exit code 1 if it expires within 30 days
## Keys and CSR
openssl genrsa -out server.key 3072 — new RSA key
openssl ecparam -genkey -name prime256v1 -noout -out server.key — new EC key (P-256)
openssl req -new -key server.key -out server.csr -subj "/CN=web01.cyberlabx.lab" -addext "subjectAltName=DNS:web01.cyberlabx.lab,DNS:intranet.cyberlabx.lab" — CSR with SANs
openssl req -in server.csr -noout -text -verify — check a CSR before sending it
openssl req -x509 -newkey rsa:3072 -nodes -keyout lab.key -out lab.crt -days 365 -subj "/CN=lab.cyberlabx.lab" — self-signed certificate for a lab
## Convert
openssl x509 -in cert.der -inform der -out cert.pem — DER to PEM
openssl x509 -in cert.pem -outform der -out cert.der — PEM to DER
openssl pkcs12 -export -inkey server.key -in server.crt -certfile chain.pem -out server.pfx — key + certificate + chain to PFX
openssl pkcs12 -in server.pfx -nokeys -out server.crt — certificate from a PFX
openssl pkcs12 -in server.pfx -nocerts -out server.key — private key from a PFX (asks for a new pass phrase)
## Test a server
openssl s_client -connect web01.cyberlabx.lab:443 -servername web01.cyberlabx.lab — TLS handshake, chain, protocol and cipher
openssl s_client -connect web01.cyberlabx.lab:443 -servername web01.cyberlabx.lab -showcerts — all certificates sent by the server
openssl s_client -connect mail.cyberlabx.lab:25 -starttls smtp — test STARTTLS on SMTP
openssl s_client -connect web01.cyberlabx.lab:443 -tls1_2 — force TLS 1.2 (fails if the server does not offer it)
## Verify
openssl verify -CAfile chain.pem cert.pem — does the chain validate?
openssl x509 -in cert.pem -noout -pubkey | openssl sha256 — hash of the certificate public key
openssl pkey -in server.key -pubout | openssl sha256 — hash of the key public part: must match the line above
:::

## File formats

| Format | Looks like | Contains |
|---|---|---|
| PEM (`.pem`, `.crt`, `.cer`, `.key`) | Text with `-----BEGIN ...-----` | One or more certificates or a key, Base64 |
| DER (`.der`, `.cer`) | Binary | One certificate |
| PKCS#12 (`.pfx`, `.p12`) | Binary, password protected | Key, certificate and chain together. What Windows imports |
| CSR (`.csr`, `.req`) | PEM text `CERTIFICATE REQUEST` | Public key and requested names |

## Get the expiry of a live certificate

```bash run
echo | openssl s_client -connect web01.cyberlabx.lab:443 -servername web01.cyberlabx.lab 2>/dev/null | openssl x509 -noout -enddate
```

## Pitfalls

- Without `-servername` the server may send its default certificate, not the one for the name you test (SNI).
- Browsers and current clients only look at the SAN, not the CN. Always put every name in the SAN.
- PFX files made with OpenSSL 3 use AES by default. Very old Windows versions cannot import them; add `-legacy` only for those.
- `-nodes` writes the private key without encryption. Use it only for labs or when the key goes straight into a protected store.

## Related scripts and tools

- [TLS and certificates](../learn/tls-certificates.html) and [PKI and AD CS](../learn/pki-adcs.html).
- [Exchange certificate problems](../troubleshoot/exchange-certificates.html).
