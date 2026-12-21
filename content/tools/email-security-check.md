---
title: "Email security checker (MX, SPF, DMARC, DKIM, MTA-STS)"
summary: "Check the mail DNS records of a domain from your browser: MX, SPF with lookup count, DMARC policy, a DKIM selector and MTA-STS."
tldr: "Type a domain (and optionally a DKIM selector). The page queries public DNS over HTTPS (Cloudflare) directly from your browser and explains what it finds. Nothing is stored."
verified: 2026-12-21
sources:
  - {title: "RFC 7208 · SPF (10 DNS lookup limit)", url: "https://www.rfc-editor.org/rfc/rfc7208"}
  - {title: "RFC 9989 · DMARC", url: "https://www.rfc-editor.org/rfc/rfc9989"}
  - {title: "RFC 6376 · DKIM", url: "https://www.rfc-editor.org/rfc/rfc6376"}
  - {title: "RFC 8461 · MTA-STS", url: "https://www.rfc-editor.org/rfc/rfc8461"}
  - {title: "Cloudflare · DNS over HTTPS JSON API", url: "https://developers.cloudflare.com/1.1.1.1/encryption/dns-over-https/make-api-requests/dns-json/"}
---

<div class="tool" id="mail-tool">
<div class="row2"><input id="mt-domain" class="tq" placeholder="example.com" autocomplete="off"><input id="mt-sel" class="tq" placeholder="DKIM selector (optional), e.g. selector1" autocomplete="off"><button class="btn" id="mt-go" type="button">Check</button></div>
<div id="mt-out"></div>
</div>

## What is checked

| Check | Good result |
|---|---|
| MX | At least one mail server |
| SPF | Exactly one `v=spf1` record, ending in `-all` or `~all`, at most 10 DNS lookups |
| DMARC | A `v=DMARC1` record at `_dmarc`, ideally `p=quarantine` or `p=reject`, with a `rua` address |
| DKIM | A key at `selector._domainkey` (you must know the selector) |
| MTA-STS | A `v=STSv1` record at `_mta-sts` (optional, protects inbound TLS) |

The SPF lookup count here covers only the top-level record (each `include`, `a`, `mx`, `ptr`, `exists`, `redirect` = 1). Nested includes add more: check the full count with a dedicated tool if you are close to 10.

Background: [SPF, DKIM and DMARC](../learn/spf-dkim-dmarc.html).
