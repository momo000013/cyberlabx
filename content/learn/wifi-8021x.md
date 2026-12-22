---
title: "Wi-Fi and 802.1X with NPS / RADIUS"
summary: "How enterprise Wi-Fi authentication works: 802.1X roles, EAP-TLS vs PEAP-MSCHAPv2, RADIUS with Windows NPS, certificates, dynamic VLANs, and how to troubleshoot with NPS logs and event IDs."
tldr: "With 802.1X the access point lets nothing through until a RADIUS server (NPS) says yes. Use EAP-TLS with machine and user certificates from your internal CA: no password to steal. PEAP-MSCHAPv2 works but depends on the client checking the server certificate. NPS writes every decision to the Security log (events 6272 and 6273)."
verified: 2026-12-22
sources:
  - {title: "Microsoft Learn · Network Policy Server (NPS)", url: "https://learn.microsoft.com/en-us/windows-server/networking/technologies/nps/nps-top"}
  - {title: "Microsoft Learn · Extensible Authentication Protocol (EAP) for network access", url: "https://learn.microsoft.com/en-us/windows-server/networking/technologies/extensible-authentication-protocol/network-access"}
  - {title: "Microsoft Learn · Certificate requirements for PEAP and EAP", url: "https://learn.microsoft.com/en-us/troubleshoot/windows-server/networking/certificate-requirements-eap-tls-peap"}
  - {title: "RFC 3580 · IEEE 802.1X RADIUS usage guidelines", url: "https://www.rfc-editor.org/rfc/rfc3580"}
  - {title: "RFC 5216 · EAP-TLS authentication protocol", url: "https://www.rfc-editor.org/rfc/rfc5216"}
---

![802.1X: supplicant, authenticator, RADIUS server](../img/dot1x.svg)

## The three roles

| Role | Who | What it does |
|---|---|---|
| Supplicant | The laptop or phone | Proves its identity with EAP |
| Authenticator | The access point, the Wi-Fi controller or the switch port | Passes EAP between the client and RADIUS; blocks traffic until accepted |
| Authentication server | RADIUS: Windows NPS, FreeRADIUS, Cisco ISE, Aruba ClearPass ... | Checks the identity against AD or certificates and returns accept or reject |

EAP travels in EAPOL frames between client and AP, then inside RADIUS (UDP 1812 for authentication, 1813 for accounting) between the AP and the server.

## Which EAP method

| Method | Client proves itself with | Server proves itself with | Notes |
|---|---|---|---|
| EAP-TLS | Certificate (machine and/or user) | Certificate | Strongest. Needs a PKI and certificate deployment (autoenrollment, Intune) |
| PEAP-MSCHAPv2 | User name and password | Certificate | Easy, but if the client does not validate the server certificate, a fake AP can capture credentials |
| PEAP-TLS | Certificate inside a TLS tunnel | Certificate | Like EAP-TLS with the identity hidden |

On current Windows with Credential Guard turned on, MSCHAPv2-based single sign-on with saved credentials is blocked: another reason to move to EAP-TLS.

## NPS building blocks

- **RADIUS clients**: each AP or controller, with its IP and a shared secret.
- **Connection request policy**: which requests NPS handles locally or forwards.
- **Network policy**: conditions (Windows group, NAS port type *Wireless - IEEE 802.11*), the EAP method, and settings returned to the AP.
- **Server certificate**: issued by your CA to the NPS server, with Server Authentication EKU; clients must trust the issuing CA.
- **Dynamic VLAN**: return the attributes Tunnel-Type = VLAN, Tunnel-Medium-Type = 802, Tunnel-Pvt-Group-ID = VLAN ID.

## Troubleshooting

:::cards
## NPS server
netsh nps show config — export the NPS configuration
Get-NpsRadiusClient — configured RADIUS clients
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=6272,6273} -MaxEvents 20 — last accepted and denied requests
auditpol /get /subcategory:"Network Policy Server" — NPS auditing on?
## Windows client
netsh wlan show interfaces — connected SSID, auth type, signal
netsh wlan show profiles — saved Wi-Fi profiles
netsh wlan show wlanreport — HTML report of recent Wi-Fi sessions
certutil -store -user My — user certificates for EAP-TLS
:::

| NPS event | Meaning |
|---|---|
| 6272 | Access granted |
| 6273 | Access denied; the *Reason Code* says why (for example 16 bad credentials, 48 no matching network policy, 265 certificate chain not trusted) |
| 6274 | Request discarded |
| 6276 | User quarantined |

## Pitfalls

- The NPS server must be registered in AD (*Register server in Active Directory*) to read dial-in properties of accounts.
- Machine authentication works before logon; user authentication only after. Decide which one gives which VLAN.
- An expired NPS server certificate breaks Wi-Fi for everyone at once. Monitor its expiry.
- Use a long random shared secret per RADIUS client, not the same one everywhere.

## Related scripts and tools

- [PKI and AD CS](pki-adcs.html): the certificates EAP-TLS needs.
- [VLANs and trunking](vlan-trunking.html) for dynamic VLAN assignment.
