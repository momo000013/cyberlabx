---
title: "How single sign-on works"
summary: "SSO with Kerberos, SAML 2.0 and OpenID Connect / OAuth 2.0 - the flows, the tokens and the security points."
tldr: "With SSO the user proves who they are once to an identity provider (IdP); applications trust signed tokens from that IdP instead of asking for passwords. Kerberos does it inside Windows networks, SAML and OpenID Connect do it for web and cloud apps. Protect the IdP like a domain controller."
verified: 2026-12-21
sources:
  - {title: "OASIS · SAML 2.0 specifications", url: "https://docs.oasis-open.org/security/saml/v2.0/"}
  - {title: "OpenID Connect Core 1.0", url: "https://openid.net/specs/openid-connect-core-1_0.html"}
  - {title: "RFC 6749 · The OAuth 2.0 Authorization Framework", url: "https://www.rfc-editor.org/rfc/rfc6749"}
  - {title: "RFC 4120 · The Kerberos Network Authentication Service (V5)", url: "https://www.rfc-editor.org/rfc/rfc4120"}
  - {title: "RFC 7636 · PKCE for OAuth public clients", url: "https://www.rfc-editor.org/rfc/rfc7636"}
  - {title: "Microsoft Learn · What is single sign-on in Microsoft Entra ID?", url: "https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/what-is-single-sign-on"}
  - {title: "Microsoft Learn · Plan a single sign-on deployment", url: "https://learn.microsoft.com/en-us/entra/identity/enterprise-apps/plan-sso-deployment"}
---

## The three families

![saml sso diagram](../img/saml-sso.svg)


| | Kerberos | SAML 2.0 | OpenID Connect (on OAuth 2.0) |
|---|---|---|---|
| Where | Windows / AD networks | Enterprise web apps | Web, mobile, APIs, cloud |
| Identity provider | Domain controller (KDC) | IdP: Entra ID, AD FS, Okta… | Same IdPs |
| Token | Tickets (TGT, service ticket) | XML assertion, signed | ID token (JWT) + access token |
| Transport | Kerberos protocol, port 88 | Browser redirects / POST | Browser redirects, HTTPS APIs |

## SAML web login, step by step

1. The user opens the application (the **service provider**, SP).
2. The SP redirects the browser to the **IdP** with an authentication request.
3. The IdP authenticates the user (password + MFA), or reuses an existing session: that is the "single" in SSO.
4. The IdP sends back a **signed assertion** through the browser.
5. The SP checks the signature with the IdP's certificate and opens a session.

## OpenID Connect, authorization code flow

1. The app redirects to the IdP with `response_type=code`, the requested scopes and a PKCE challenge.
2. The user signs in at the IdP.
3. The IdP redirects back with a short-lived **code**.
4. The app exchanges the code (plus the PKCE verifier) for an **ID token** (who the user is) and an **access token** (what it may call).

OAuth 2.0 alone is for **authorisation** (access to an API). OpenID Connect adds **authentication** (who the user is).

## In Microsoft Entra ID

Entra ID offers several SSO modes per enterprise application:

| Mode | When |
|---|---|
| **OpenID Connect / OAuth** | Cloud apps that support it: Microsoft's first choice |
| **SAML** | Existing apps that do not support OIDC |
| **Password-based** | Apps with an HTML login form: Entra ID stores the credential and fills it in |
| **Integrated Windows Authentication / header-based** | On-premises apps published through Entra Application Proxy |
| **Linked** | The app already has SSO elsewhere (for example AD FS); Entra only shows the tile |
| **Disabled** | The app is not ready for SSO yet |

Prefer federation every time the application supports it, and put Conditional Access (MFA, compliant device) in front of it.

## Security points

- The IdP is the key to every app: **MFA, conditional access and monitoring** of sign-ins are mandatory.
- **Token theft** (session cookies, refresh tokens) bypasses MFA. Shorten lifetimes, bind tokens to devices where possible.
- Watch for **consent phishing**: a malicious app asking users to grant it access to mail or files.
- In SAML, the signing certificate expires: plan its rollover with each application.
- Kerberos SSO depends on time sync (5 minutes tolerance by default) and correct SPNs.
