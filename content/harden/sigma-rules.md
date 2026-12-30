---
title: "Write and convert Sigma detection rules"
summary: "Sigma is one detection rule format that converts to Splunk, Elastic and Microsoft Sentinel queries. Two Windows rules, and the commands to convert them."
tldr: "Write the detection once in YAML, check it, then convert it to your SIEM's query language. Always test the query on your own logs before turning it into an alert."
verified: 2026-12-22
sources:
  - {title: "SigmaHQ · Rule repository", url: "https://github.com/SigmaHQ/sigma"}
  - {title: "SigmaHQ · sigma-cli", url: "https://github.com/SigmaHQ/sigma-cli"}
  - {title: "SigmaHQ · pySigma", url: "https://github.com/SigmaHQ/pySigma"}
  - {title: "Microsoft · Sysmon", url: "https://learn.microsoft.com/en-us/sysinternals/downloads/sysmon"}
  - {title: "MITRE ATT&CK · T1059.001 PowerShell", url: "https://attack.mitre.org/techniques/T1059/001/"}
  - {title: "AttackIQ · pySigma Kusto backend", url: "https://github.com/AttackIQ/pySigma-backend-kusto"}
  - {title: "MITRE ATT&CK · T1685.005 Clear Windows Event Logs", url: "https://attack.mitre.org/techniques/T1685/005/"}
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

## Rule 3: PowerShell with an encoded command (Sysmon)

This rule reads process creation: Sysmon event 1. Save as `ps_encoded.yml`.

```yaml extract
title: PowerShell Started With An Encoded Command
id: 5b9e1f30-2a7c-4c88-b1d4-93a6e0c7f241
status: experimental
logsource:
    category: process_creation
    product: windows
detection:
    selection_image:
        Image|endswith:
            - '\powershell.exe'
            - '\pwsh.exe'
    selection_args:
        CommandLine|contains:
            - ' -enc '
            - ' -EncodedCommand '
    condition: selection_image and selection_args
falsepositives:
    - Management tools that pass scripts this way
level: medium
```

It only catches these two spellings: PowerShell also accepts other short forms of the parameter.

## Logs each rule needs

| Rule | Log source | What must be enabled | MITRE ATT&CK |
|---|---|---|---|
| Log cleared | Security, event 1102 | Written by default | T1685.005 |
| Kerberoasting | Security on domain controllers, event 4769 | Audit Kerberos Service Ticket Operations | T1558.003 |
| Encoded PowerShell | Sysmon, event 1 | Sysmon installed with process creation | T1059.001 |

To see the content of PowerShell scripts as well, enable Script Block Logging (event 4104).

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

For the Sysmon rule, add the Sysmon pipeline:

```bash run
python -m pip install pysigma-pipeline-sysmon
sigma convert -t splunk -p sysmon -p splunk_windows ps_encoded.yml
```

Result for the Kerberoasting rule in Splunk:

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

For Microsoft Defender XDR, the process rule converts without the table file:

```bash run
sigma-kusto/bin/sigma convert -t kusto -p microsoft_xdr ps_encoded.yml
```

## Test it in a lab

Run this harmless command on a test machine with Sysmon (it only prints the word `test`), then check that your query finds it.

```powershell run
powershell.exe -EncodedCommand VwByAGkAdABlAC0ATwB1AHQAcAB1AHQAIAAnAHQAZQBzAHQAJwA=
```

## Before you turn it into an alert

1. Run the query on past data and count the matches.
2. Explain each match: attack, or normal activity to exclude.
3. Trigger the event in a lab and check that the query finds it.
4. Check the rule again after each update of the converter.

See also [how a SIEM works](../learn/siem.html) and [attack then detect](attack-detect.html).

For AWS, Entra ID and Google Cloud, see [Sigma rules for cloud logs](sigma-cloud-rules.html).
