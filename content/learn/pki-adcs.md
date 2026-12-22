---
title: "PKI and Active Directory Certificate Services"
summary: "How a PKI works and how AD CS implements it: root and issuing CAs, certificate templates, enrollment and autoenrollment, revocation with CRL and OCSP, and the commands to run a CA day to day."
tldr: "A PKI is a chain of trust: an offline root CA signs an issuing CA, which signs certificates for users and machines. AD CS adds templates and autoenrollment from Active Directory. Keep the root offline, publish CRLs where every client can reach them, and treat template permissions as a security boundary."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Active Directory Certificate Services overview", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-cs/active-directory-certificate-services-overview"}
  - {title: "Microsoft Learn · certutil", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/certutil"}
  - {title: "Microsoft Learn · Certificate templates", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-cs/certificate-template-concepts"}
  - {title: "Microsoft Learn · Configure certificate autoenrollment", url: "https://learn.microsoft.com/en-us/windows-server/networking/core-network-guide/cncg/server-certs/configure-server-certificate-autoenrollment"}
  - {title: "RFC 5280 · X.509 certificate and CRL profile", url: "https://www.rfc-editor.org/rfc/rfc5280"}
---

## The chain of trust

![Two-tier PKI chain of trust](../img/pki-chain.svg)

- A client trusts a certificate when it can build a chain up to a root in its trusted root store, every certificate is in its validity period and none is revoked.
- **Two tiers** is the usual design: an offline standalone root, one or more enterprise issuing CAs joined to the domain.
- The root signs only issuing CAs and a CRL from time to time. Keep it powered off, with its key protected (ideally an HSM).

## AD CS pieces

| Piece | Role |
|---|---|
| Enterprise CA | Issuing CA integrated with AD: uses templates, publishes to AD |
| Standalone CA | No AD integration. Used for the offline root |
| Certificate template | Rules for a type of certificate: purpose (EKU), key size, validity, who may enroll, where the subject name comes from |
| Autoenrollment | Group Policy that lets users and computers request and renew certificates on their own |
| CRL Distribution Point (CDP) | URL where clients download the revocation list |
| Authority Information Access (AIA) | URL where clients download the CA certificate to build the chain |
| Online Responder | OCSP service: answers "is this certificate revoked?" one at a time |
| Web enrollment / CES / CEP | Request certificates over HTTP; often not needed and a known attack surface |

## Day-to-day commands

:::cards
## CA health
certutil -ping — is the CA service answering?
certutil -CAInfo — CA name, type, certificate and CRL state
certutil -getconfig — CA configuration string
pkiview.msc — Enterprise PKI view: CDP and AIA reachability for every CA
## Certificates
certutil -view -restrict "NotAfter<=12/31/2026,Disposition=20" -out "RequestID,CommonName,NotAfter,CertificateTemplate" — issued certificates expiring before a date
certutil -verify -urlfetch cert.cer — build the chain and check revocation like a client
certutil -dump cert.cer — show a certificate in detail
certreq -new request.inf request.req — create a request from an INF file
## Revocation
certutil -revoke <serial> 1 — revoke (reason 1 = key compromise)
certutil -crl — publish a new CRL now
certutil -urlcache * delete — clear the client URL cache to test fresh CRL download
## Templates
certutil -CATemplates — templates published on this CA
certutil -v -template "WebServer" — template settings
:::

## Revocation

- A CRL has a validity period. If clients cannot download a fresh one before the old one expires, chain validation fails for **every** certificate of that CA.
- Publish the CDP over HTTP on a highly available URL. LDAP-only CDPs fail for non-domain clients.
- The offline root's CRL must be renewed and copied to the CDP before it expires: put a calendar reminder on it.

## Pitfalls

- A template that lets the requester supply the subject and allows client authentication lets any enrollee become anyone. See [AD CS hardening](../harden/adcs-hardening.html).
- Changing a CA's name after installation is not supported. Choose a name without the server name in it.
- SHA-1 and 1024-bit keys are no longer trusted by current clients. Use SHA-256 and at least 2048-bit RSA.

## Related scripts and tools

- [AD CS hardening (ESC1 to ESC8)](../harden/adcs-hardening.html).
- [TLS and certificates](tls-certificates.html) and the [OpenSSL cheat sheet](../commands/openssl.html).
