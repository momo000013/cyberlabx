---
title: "Edge and Chrome enterprise hardening"
summary: "Manage Edge and Chrome with policy: extension allow-list, SmartScreen and Safe Browsing, password manager, DNS over HTTPS, automatic updates, and how to check what is applied."
tldr: "Block all extensions and allow the ones you reviewed, enforce SmartScreen or Safe Browsing, keep automatic updates on, and verify on a client with edge://policy or chrome://policy."
verified: 2026-12-23
attack: [T1176, T1189, T1555.003]
sources:
  - {title: "Microsoft Learn · Configure Microsoft Edge for Windows with policy settings", url: "https://learn.microsoft.com/en-us/deployedge/configure-microsoft-edge"}
  - {title: "Microsoft Learn · Edge policy ExtensionInstallBlocklist", url: "https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/extensioninstallblocklist"}
  - {title: "Microsoft Learn · Edge policy SmartScreenEnabled", url: "https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/smartscreenenabled"}
  - {title: "Microsoft Learn · Microsoft Edge update policies", url: "https://learn.microsoft.com/en-us/deployedge/microsoft-edge-update-policies"}
  - {title: "Microsoft · Security Compliance Toolkit download", url: "https://www.microsoft.com/en-us/download/details.aspx?id=55319"}
  - {title: "Google Help · Set Chrome browser policies on managed PCs", url: "https://support.google.com/chrome/a/answer/187202?hl=en"}
  - {title: "Google Help · View a device's current Chrome policies", url: "https://support.google.com/chrome/a/answer/9024365?hl=en"}
  - {title: "Google Help · Manage Chrome updates (Windows)", url: "https://support.google.com/chrome/a/answer/6350036?hl=en"}
  - {title: "Chrome Enterprise · SafeBrowsingProtectionLevel", url: "https://chromeenterprise.google/policies/safe-browsing-protection-level/"}
  - {title: "Chrome Enterprise · ExtensionInstallBlocklist", url: "https://chromeenterprise.google/policies/extension-install-blocklist/"}
  - {title: "Microsoft Learn · Edge policy DnsOverHttpsMode", url: "https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/dnsoverhttpsmode"}
  - {title: "Microsoft Learn · Edge policy PasswordManagerEnabled", url: "https://learn.microsoft.com/en-us/deployedge/microsoft-edge-policies/passwordmanagerenabled"}
  - {title: "Chrome Enterprise · DnsOverHttpsMode", url: "https://chromeenterprise.google/policies/dns-over-https-mode/"}
  - {title: "Chrome Enterprise · PasswordManagerEnabled", url: "https://chromeenterprise.google/policies/password-manager-enabled/"}
  - {title: "Google Help · Manage Chrome browser with Windows device management", url: "https://support.google.com/chrome/a/answer/10407780?hl=en"}
---

## Before you start

- You need: the Edge and Chrome administrative templates (ADMX) in your Group Policy central store, or Intune, and a list of the extensions people really use.
- Good to know: blocking extensions disables the installed ones at once. Collect the list first.

## Where the policies live

| Browser | Group Policy | Registry | Check on a client |
|---|---|---|---|
| Edge | `Administrative Templates > Microsoft Edge` | `HKLM\SOFTWARE\Policies\Microsoft\Edge` | `edge://policy` |
| Chrome | Google Chrome templates | `HKLM\Software\Policies\Google\Chrome` | `chrome://policy` |

For Edge, the **Microsoft Edge** folder is mandatory; **Default Settings (users can override)** is only a starting value. Microsoft publishes an Edge security baseline in the Security Compliance Toolkit: import it in a test OU first.

## Settings worth enforcing

| Goal | Edge policy | Chrome policy |
|---|---|---|
| No unreviewed extensions | `ExtensionInstallBlocklist` = `*`, then `ExtensionInstallAllowlist` | Same names |
| Phishing and malware protection | `SmartScreenEnabled` = 1 | `SafeBrowsingProtectionLevel` = 1 (standard) or 2 (enhanced) |
| No click-through on warnings | `PreventSmartScreenPromptOverride` and `...ForFiles` = 1 | |
| Block unwanted applications | `SmartScreenPuaEnabled` = 1 (off by default) | |
| Passwords in a managed vault only | `PasswordManagerEnabled` = 0 | `PasswordManagerEnabled` disabled |
| Encrypted DNS as you decide | `DnsOverHttpsMode`: `off`, `automatic` or `secure` | Same name and values |
| Site isolation cannot be turned off | `SitePerProcess` = 1 | `SitePerProcess` enabled |

Notes:

- On Windows, the Edge SmartScreen policies apply to devices joined to a domain or enrolled in management (Pro or Enterprise).
- `DnsOverHttpsMode` set to `secure` has no fallback and needs a resolver template. It can bypass internal DNS filtering: choose on purpose. On managed devices where it is not set, DNS over HTTPS is off.
- Turning off the password manager stops new saves; passwords already saved stay usable.

## Updates

- Edge: `HKLM\SOFTWARE\Policies\Microsoft\EdgeUpdate`, `UpdateDefault` = 1 (always allow) is the recommended value.
- Chrome: `Administrative Templates > Google > Google Update > Applications > Google Chrome`, **Update policy override** = allow updates.
- A target version prefix pins a version: use it only as a short, dated exception.

## Check

:::cards
## On a client
edge://policy — applied Edge policies and their source
chrome://policy — applied Chrome policies, "Reload policies"
gpupdate /force — apply Group Policy now
## Read the registry
reg query HKLM\SOFTWARE\Policies\Microsoft\Edge /s — Edge policy keys
reg query HKLM\SOFTWARE\Policies\Google\Chrome /s — Chrome policy keys
:::

## Pitfalls

- A blocklist of `*` without an allow-list removes extensions the business depends on.
- Before using enhanced protection, check what it sends to the vendor against your privacy rules.
- Old web applications may need exceptions. List them with an owner and an end date instead of relaxing the policy for everyone.

## Related

- [Analyse a suspicious email](phishing-analysis.html), [Defender attack surface reduction rules](attack-surface-reduction.html) and [How DNS works](../learn/dns.html).
