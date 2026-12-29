---
title: "Sigma rules for AWS, Entra ID and Google Cloud"
summary: "Four Sigma detection rules for cloud logs: CloudTrail stopped, AWS root used, secret added to an Entra application, Google service account key created. With the command to convert them."
tldr: "Start with the four events that should almost never happen without a ticket. Convert the rules, run them on past logs, then create the alert."
verified: 2026-12-29
sources:
  - {title: "SigmaHQ · Cloud rules", url: "https://github.com/SigmaHQ/sigma/tree/master/rules/cloud"}
  - {title: "MITRE ATT&CK · Cloud matrix", url: "https://attack.mitre.org/matrices/enterprise/cloud/"}
  - {title: "AWS · CloudTrail user guide", url: "https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-user-guide.html"}
  - {title: "Google Cloud · Cloud Audit Logs", url: "https://docs.cloud.google.com/logging/docs/audit"}
---

How Sigma works and how to install the converter: [write and convert Sigma rules](sigma-rules.html). The rules below are ours. SigmaHQ keeps many more in its cloud folder.

## Rule 1: CloudTrail stopped or changed

Save as `aws_trail.yml`.

```yaml extract
title: AWS CloudTrail Logging Stopped Or Weakened
id: 0d4b7f5e-6a13-4c52-9a87-51c2f0b6d301
status: experimental
logsource:
    product: aws
    service: cloudtrail
detection:
    selection:
        eventSource: cloudtrail.amazonaws.com
        eventName:
            - StopLogging
            - DeleteTrail
            - PutEventSelectors
    condition: selection
falsepositives:
    - Planned change of the logging configuration
level: high
```

## Rule 2: the root user did something

Save as `aws_root.yml`.

```yaml extract
title: AWS Root User Activity
id: 5c8e2a90-3f47-4d1b-b6e2-7a90c4d5e602
status: experimental
logsource:
    product: aws
    service: cloudtrail
detection:
    selection:
        userIdentity.type: Root
    filter_aws_service:
        eventType: AwsServiceEvent
    condition: selection and not filter_aws_service
falsepositives:
    - The few tasks that only the root user can do
level: high
```

## Rule 3: a secret was added to an Entra application

An attacker who adds a secret to an existing application keeps access after the password of the stolen account is changed. Save as `entra_secret.yml`.

```yaml extract
title: Secret Or Certificate Added To An Entra Application
id: 91f3c6d8-2b75-4e0a-8d49-c6b1e7f2a903
status: experimental
logsource:
    product: azure
    service: auditlogs
detection:
    selection:
        OperationName|contains:
            - 'Certificates and secrets management'
            - 'Add service principal credentials'
    condition: selection
falsepositives:
    - Normal renewal by the application owner
level: high
```

## Rule 4: a Google service account key was created

Save as `gcp_key.yml`.

```yaml extract
title: Google Cloud Service Account Key Created
id: e27a4b16-8c3d-4f95-a1b0-38d6f9c7e504
status: experimental
logsource:
    product: gcp
    service: gcp.audit
detection:
    selection:
        gcp.audit.method_name|endswith: '.CreateServiceAccountKey'
    condition: selection
falsepositives:
    - A key requested by a team, with a ticket
level: medium
```

## What each rule needs

| Rule | Log | Enabled by default? | MITRE ATT&CK |
|---|---|---|---|
| CloudTrail stopped | CloudTrail management events | Event history of 90 days, a trail is needed for more | T1685.002 |
| Root activity | CloudTrail management events | Same | T1078.004 |
| Secret added | Entra ID audit logs | Yes, export them to keep them longer | T1098.001 |
| Key created | Admin Activity audit log | Yes | T1098.001 |

## Convert

These rules use the field names of the source logs, so no Windows pipeline is needed:

```bash run
sigma convert -t splunk --without-pipeline aws_trail.yml
sigma convert -t splunk --without-pipeline aws_root.yml
```

Results:

```text
eventSource="cloudtrail.amazonaws.com" (eventName IN ("StopLogging", "DeleteTrail", "PutEventSelectors"))
userIdentity.type="Root" NOT eventType="AwsServiceEvent"
```

Field names depend on how the logs reach your SIEM. In Microsoft Sentinel, for example, the Entra audit logs are in the `AuditLogs` table and the operation is in `OperationName`. Compare the field names with a real event before you rely on a query.

## The same check by hand

Without a SIEM, you can still ask each cloud directly:

```bash run
aws cloudtrail lookup-events --lookup-attributes AttributeKey=EventName,AttributeValue=StopLogging --max-results 20
gcloud logging read 'protoPayload.methodName:"CreateServiceAccountKey"' --freshness=30d --limit=20
```

`lookup-events` answers for one region and 90 days.

In Microsoft Sentinel or Log Analytics:

```text
AuditLogs
| where TimeGenerated > ago(30d)
| where OperationName has "Certificates and secrets management" or OperationName has "Add service principal credentials"
| project TimeGenerated, OperationName, InitiatedBy, TargetResources
```

## Before you turn it into an alert

1. Run the rule on 30 days of logs and explain each match.
2. Trigger the event yourself in a test account.
3. Write in the alert what to do next: who to call, which key to disable.

Practise on data: [cloud log exercises with answers](../training/cloud-log-exercises.html).
