---
title: "Windows Event ID decoder"
summary: "Type a Windows event ID (4625, 7045, 1102…) or a word and see what it means, which log it is in and what to watch for."
tldr: "Covers the security-relevant Security, System, PowerShell and Sysmon events listed on this site. Data comes from the Windows Event IDs page."
verified: 2026-12-21
sources:
  - {title: "Microsoft Learn · Appendix L, Events to Monitor", url: "https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/appendix-l--events-to-monitor"}
---

<div class="tool" id="ev-tool">
<input id="ev-in" class="tq" placeholder="4625, logon, service, cleared…" autocomplete="off">
<div id="ev-out" class="list"></div>
</div>

Full list and query commands: [Windows Event IDs that matter](../harden/event-ids.html).
