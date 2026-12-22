---
title: "FortiGate CLI"
summary: "Status, packet capture and debug flow on FortiOS."
tldr: "get system status for the version, diagnose sniffer packet to see traffic, diagnose debug flow to see why a packet is dropped. Always disable debug afterwards."
verified: 2026-12-22
sources:
  - {title: "Fortinet · CLI troubleshooting cheat sheet", url: "https://docs.fortinet.com/document/fortigate/7.6.0/cli-troubleshooting-cheat-sheet/420966/cli-troubleshooting-cheat-sheet"}
  - {title: "Fortinet · Sniffer trace", url: "https://docs.fortinet.com/document/fortigate/7.0.0/administration-guide/680228/performing-a-sniffer-trace-cli-and-packet-capture"}
---

## Before you start

- You need: SSH or console access with an administrator profile.
- Good to know: `get`, `show`, `diagnose sniffer` and `diagnose debug flow` observe; debug and sniffer load the device, so filter them and stop them after use. Commands vary between FortiOS versions.

:::cards
## System
get system status — model, version, serial
get system performance status — CPU and memory
execute time — current time
diagnose debug crashlog read — crash history
## Sniffer
diagnose sniffer packet any "host 192.0.2.10" 4 — traffic of one host, with interface
diagnose sniffer packet port1 none 1 3 — three packets on port1
CTRL+C — stop the capture
## HA and support
get system ha status — cluster state
execute tac report — report for a support case
:::

## Why is this packet dropped?

```text
diagnose debug flow filter addr 192.0.2.10
diagnose debug flow trace start 20
diagnose debug enable
```

When done:

```text
diagnose debug disable
diagnose debug reset
```
