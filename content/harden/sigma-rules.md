---
title: "Write and convert Sigma detection rules"
summary: "Sigma is one detection rule format that converts to Splunk, Elastic and Microsoft Sentinel queries. Two Windows rules, and the commands to convert them."
tldr: "Write the detection once in YAML, check it, then convert it to your SIEM's query language. Always test the query on your own logs before turning it into an alert."
verified: 2026-12-22
sources:
  - {title: "SigmaHQ · Rule repository", url: "https://github.com/SigmaHQ/sigma"}
  - {title: "SigmaHQ · sigma-cli", url: "https://github.com/SigmaHQ/sigma-cli"}
  - {title: "SigmaHQ · pySigma", url: "https://github.com/SigmaHQ/pySigma"}
  - {title: "AttackIQ · pySigma Kusto backend", url: "https://github.com/AttackIQ/pySigma-backend-kusto"}
  - {title: "MITRE ATT&CK · T1070.001 Clear Windows Event Logs", url: "https://attack.mitre.org/techniques/T1070/001/"}
  - {title: "MITRE ATT&CK · T1558.003 Kerberoasting", url: "https://attack.mitre.org/techniques/T1558/003/"}
---

## The four parts of a rule

| Part | What it says |
|---|---|
| `title`, `id`, `level` | Name, unique identifier (a UUID) and severity |
| `logsource` | Which logs the rule reads, for example Windows Security |
| `detection` | The field values to match, and the `condition` that combines them |
| `falsepositives` | Normal activity that can also match |

## Rule 1: the Security log was cleared

Event 1102 is written when someone clears the Windows Security log. Save as `log_cleared.yml`.

```yaml extract
title: Windows Security Event Log Cleared
id: 3f6c1a52-9b0e-4d7a-8a53-2c7b4b1d9e11
status: experimental
logsource:
    product: windows
    service: security
detection:
    selection:
        EventID: 1102
    condition: selection
falsepositives:
    - Planned maintenance by an administrator
level: high
```

## Rule 2: possible Kerberoasting

Event 4769 with RC4 encryption (`0x17`) for a user service account. Computer accounts (ending with `$`) are excluded. Save as `kerberoast.yml`.

```yaml extract
title: Kerberos Service Ticket Requested With RC4
id: 8a2d4c7e-51b3-4f0a-9c6d-7e2f1a4b5c22
status: experimental
logsource:
    product: windows
    service: security
detection:
    selection:
        EventID: 4769
        TicketEncryptionType: '0x17'
    filter_computers:
        ServiceName|endswith: '$'
    condition: selection and not filter_computers
falsepositives:
    - Old systems or applications that still require RC4
level: medium
```

## Convert to Splunk or Elastic

Install the converter and the two backends (Python required):

```bash run
python -m pip install sigma-cli pysigma-backend-splunk pysigma-backend-elasticsearch
```

Convert:

```bash run
sigma convert -t splunk -p splunk_windows kerberoast.yml
sigma convert -t lucene -p ecs_windows kerberoast.yml
```

Result for Splunk:

```text
source="WinEventLog:Security" EventCode=4769 TicketEncryptionType="0x17" NOT ServiceName="*$"
```

Field names differ from one collector to another (the Elastic query assumes Winlogbeat-style names): compare them with your own events before you rely on a query.

## Convert to Microsoft Sentinel (KQL)

On 22.12.2026 the Kusto backend did not load with the latest pySigma, so install it in its own environment with older versions:

```bash run
python -m venv sigma-kusto
sigma-kusto/bin/pip install "pysigma<2" "sigma-cli<2" pysigma-backend-kusto
```

On Windows, the folder is `sigma-kusto\Scripts` instead of `sigma-kusto/bin`.

The backend needs to know which table to query. Save this as `securityevent.yml` if your events are in the `SecurityEvent` table:

```yaml extract
name: windows-security-to-SecurityEvent
priority: 5
transformations:
  - id: security_event_table
    type: set_state
    key: query_table
    val: SecurityEvent
```

```bash run
sigma-kusto/bin/sigma convert -t kusto -p securityevent.yml -p azure_monitor kerberoast.yml
```

Result:

```text
SecurityEvent
| where (EventID == 4769 and TicketEncryptionType =~ "0x17") and (not(ServiceName endswith "$"))
```

## Before you turn it into an alert

1. Run the query on past data and count the matches.
2. Explain each match: attack, or normal activity to exclude.
3. Trigger the event in a lab and check that the query finds it.
4. Check the rule again after each update of the converter.

See also [how a SIEM works](../learn/siem.html) and [attack then detect](attack-detect.html).
