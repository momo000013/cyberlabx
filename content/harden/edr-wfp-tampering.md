---
title: "Detect EDR blinding through Windows Filtering Platform"
summary: "How attackers with admin rights use Windows Filtering Platform rules to cut an EDR agent from its cloud, which audit events reveal it (5446 to 5450), and how to check the filters on a suspicious host."
tldr: "A silent EDR agent is an alert in itself. Turn on Windows Filtering Platform auditing, forward events 5446 to 5450, look for new filters that name a security product, and alert when an agent stops reporting."
verified: 2026-12-24
attack: [T1686, T1685]
sources:
  - {title: "SCRT blog · Blinding EDRs: A deep dive into WFP manipulation (Florian Audon, 25 Aug 2025)", url: "https://blog.scrt.ch/2025/08/25/blinding-edrs-a-deep-dive-into-wfp-manipulation/"}
  - {title: "Microsoft Learn · Event 5447: a WFP filter has been changed", url: "https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-10/security/threat-protection/auditing/event-5447"}
  - {title: "Microsoft Learn · auditpol set", url: "https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/auditpol-set"}
---

## How it works

The **Windows Filtering Platform (WFP)** is the engine under Windows Firewall. Any process with administrator rights can add filters to it. An attacker who already has those rights can add a filter that blocks the EDR agent's outbound connections. The agent keeps running and looks healthy on the machine, but its console no longer receives anything.

The same engine is often used by EDR products to **isolate** a host, so changed filters can also weaken an isolation.

## Events to collect

These events go to the **Security** log, and only when auditing is on.

| ID | What changed |
|---|---|
| 5446 | A WFP callout |
| 5447 | A WFP filter: the one to start with |
| 5448 | A WFP provider |
| 5449 | A WFP provider context |
| 5450 | A WFP sub-layer |

Event 5447 belongs to the subcategory **Audit Other Policy Change Events**. Turn on **Filtering Platform Policy Change** as well to cover the platform's other changes.

## Turn on auditing

```powershell run
# Current state (read-only)
auditpol /get /category:"Policy Change"
```

```powershell run
# Changes the system: enable success auditing on this machine
auditpol /set /subcategory:"Other Policy Change Events" /success:enable
auditpol /set /subcategory:"Filtering Platform Policy Change" /success:enable
```

Subcategory names are translated on a non-English Windows. For a domain, use a GPO: `Computer Configuration\Policies\Windows Settings\Security Settings\Advanced Audit Policy Configuration`.

## Look for suspicious filters

```powershell run
# Filter changes of the last 24 hours, with the useful fields
Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 5447; StartTime = (Get-Date).AddDays(-1) } |
    ForEach-Object {
        $d = @{}
        ([xml]$_.ToXml()).Event.EventData.Data | ForEach-Object { $d[$_.Name] = $_.'#text' }
        [pscustomobject]@{
            Time = $_.TimeCreated; User = $d.UserName; ProcessId = $d.ProcessId
            Provider = $d.ProviderName; Filter = $d.FilterName; Layer = $d.LayerName; Conditions = $d.Conditions
        }
    } | Format-List
```

```powershell run
# Export every current filter to an XML file, then search it for your EDR's process names
netsh wfp show filters file=C:\Temp\wfp-filters.xml
```

What deserves a closer look:

- a condition that contains the path of a security product (EDR, antivirus, log agent)
- a change made by a normal admin account outside a maintenance window
- a filter with no provider name, or a name that imitates a Microsoft one

## Alerts to build

1. **Agent silent, host alive**: the EDR console has seen nothing for an hour, but the host still answers or still sends logs. This works even without WFP events.
2. **5447 whose conditions name a security product**.
3. **4719**: the audit policy was changed, possibly to hide the rest.
4. **During an isolation**: test from the host that an outbound connection really fails.

## Pitfalls

- Event 5447 is noisy: Windows creates it during normal Group Policy refreshes. Microsoft describes it mainly as a troubleshooting event. Filter on the conditions, never alert on every event.
- An attacker who can block the EDR can also block the log forwarder. That is why the "agent silent" alert must run on the central side.
- Everything here needs administrator rights first: limiting local admins remains the best protection.
- Use the EDR's own tamper protection, and ask the vendor how it reacts to added WFP filters.

## Related scripts and tools

- Script [Get-ClxLocalAdmins](../scripts/get-clxlocaladmins.html): who could do this on each machine.
- [Windows Event IDs that matter](event-ids.html), [Attack then detect](attack-detect.html) and [Sysmon: deploy and tune](sysmon.html).
- [Microsoft Defender for Endpoint basics](../learn/defender-for-endpoint.html).

## Credit

Topic inspired by research published on the [SCRT blog](https://blog.scrt.ch/2025/08/25/blinding-edrs-a-deep-dive-into-wfp-manipulation/) by Florian Audon. Read the original for the inner workings of WFP and the advice for EDR vendors.
