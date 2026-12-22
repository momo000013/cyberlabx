---
title: "Exchange certificate problems"
summary: "Fix Exchange Server certificate issues: expired or wrong certificate on IIS and SMTP, the Exchange Server Auth Certificate (OAuth), transport event 12014, back-end bindings and renewal steps."
tldr: "List the certificates with Get-ExchangeCertificate and check expiry, services and status. The public certificate serves IIS (port 443) and SMTP. The self-signed back-end certificate on port 444 and the Exchange Server Auth Certificate are separate: never delete them, and renew the auth certificate before it expires."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Get-ExchangeCertificate", url: "https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-exchangecertificate"}
  - {title: "Microsoft Learn · Enable-ExchangeCertificate", url: "https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/enable-exchangecertificate"}
  - {title: "Microsoft Learn · Import-ExchangeCertificate", url: "https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/import-exchangecertificate"}
  - {title: "Microsoft Learn · Digital certificates and encryption in Exchange Server", url: "https://learn.microsoft.com/en-us/exchange/architecture/client-access/certificates"}
  - {title: "Microsoft Learn · Maintain (rotate) the Exchange Server Auth Certificate", url: "https://learn.microsoft.com/en-us/exchange/plan-and-deploy/integration-with-sharepoint-and-skype/maintain-oauth-certificate"}
  - {title: "Microsoft CSS-Exchange · MonitorExchangeAuthCertificate", url: "https://microsoft.github.io/CSS-Exchange/Admin/MonitorExchangeAuthCertificate/"}
---

## Before you start

- You need: the Exchange Management Shell with Organization Management rights.
- Good to know: `Get-` commands only read. `Enable-ExchangeCertificate` changes which certificate a service uses; plan it outside office hours and do it on every server.

## Commands

:::cards
## Check
Get-ExchangeCertificate | Format-List Thumbprint, Subject, CertificateDomains, NotAfter, Services, Status — all certificates of this server
Get-ExchangeCertificate | Where-Object NotAfter -lt (Get-Date).AddDays(30) — expiring within 30 days
Get-ExchangeCertificate -Server CLX-EX02 — another server
(Get-AuthConfig).CurrentCertificateThumbprint — thumbprint of the OAuth (auth) certificate
## Renew
New-ExchangeCertificate -GenerateRequest -SubjectName "CN=mail.cyberlabx.lab" -DomainName mail.cyberlabx.lab, autodiscover.cyberlabx.lab -RequestFile C:\Temp\mail.req — create a CSR
Import-ExchangeCertificate -Server CLX-EX01 -FileData ([System.IO.File]::ReadAllBytes('C:\Temp\mail.pfx')) -Password (Read-Host -AsSecureString) -PrivateKeyExportable $true — import a PFX
Enable-ExchangeCertificate -Thumbprint <thumbprint> -Services IIS, SMTP — assign it to IIS and SMTP
## Transport
Get-ReceiveConnector | Format-List Name, Fqdn, TlsCertificateName — certificate pinned on receive connectors
Get-SendConnector | Format-List Name, Fqdn, TlsCertificateName — and on send connectors
:::

## Which certificate does what

| Certificate | Where | Notes |
|---|---|---|
| Public (third-party) certificate | IIS *Default Web Site* port 443, SMTP | Names: mail, autodiscover, plus any other published names |
| *Microsoft Exchange* self-signed | IIS *Exchange Back End* port 444 | Front end to back end traffic. Leave it alone |
| *Microsoft Exchange Server Auth Certificate* | OAuth between servers, hybrid, Office Online Server | Self-signed, valid 5 years. Renew it before it expires |
| *WMSVC* | Web management service | Not used by clients |

## Common problems

| Symptom | Cause | Fix |
|---|---|---|
| Browser warning on OWA, Outlook asks about the certificate | Expired or name mismatch on port 443 | Renew, import on **every** server, enable for IIS |
| OWA or ECP login loop, blank page, hybrid free/busy broken | Exchange Server Auth Certificate expired | Create a new auth certificate and publish it (see the Microsoft rotation page), or run the CSS-Exchange script |
| Event 12014 (MSExchangeTransport) | No certificate in the store matches the connector FQDN for STARTTLS | Enable a certificate with that FQDN for SMTP, or set the connector FQDN to a name the certificate covers |
| Partners refuse TLS after renewal | `TlsCertificateName` on a connector still points to the old certificate | Set it to the new one: `<I>issuer<S>subject` format |
| Outlook still sees the old certificate | Certificate changed on one server only, or IIS not refreshed | Check all servers; `iisreset` if the binding did not update |

## Renewal steps

1. Create the CSR on one server (or use the existing CA process), get the certificate back.
2. Complete or import it on the first server, then export it **with the private key** and import it on the others.
3. `Enable-ExchangeCertificate` for IIS and SMTP on each server. Answer **No** when it asks to replace the default SMTP certificate only if you want to keep the old one for internal transport.
4. Update `TlsCertificateName` on connectors that pin a certificate.
5. Test OWA, Outlook, Autodiscover and a mail to an external domain with TLS.
6. Remove the old certificate only after a few days without errors.

## Pitfalls

- Deleting the back-end self-signed certificate breaks OWA, ECP and EWS. If it happened, create a new one with `New-ExchangeCertificate` and bind it on port 444.
- Load balancers and reverse proxies doing SSL offload have their own copy of the certificate: renew it there too.
- Hybrid: the certificate used by the hybrid connectors is pinned. Run the Hybrid Configuration Wizard again after a renewal.

## Related scripts and tools

- Script [Test-ClxExchangeHealth](../scripts/test-clxexchangehealth.html): morning check that includes certificate expiry.
- [TLS and certificates](../learn/tls-certificates.html): chain, SAN and SCHANNEL basics.
