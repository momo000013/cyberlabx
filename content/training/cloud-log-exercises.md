---
title: "Cloud log exercises with answers"
summary: "Three SOC cases on synthetic cloud logs: a leaked AWS key, a device code phishing in Entra ID, a stolen Google Cloud service account. Files to download, questions and answers."
tldr: "Download a file, find the attacker's address, rebuild the story in order, then open the answers. Everything is synthetic: no real person, company or account."
verified: 2026-12-29
sources:
  - {title: "AWS · CloudTrail user guide", url: "https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-user-guide.html"}
  - {title: "Google Cloud · Cloud Audit Logs", url: "https://docs.cloud.google.com/logging/docs/audit"}
  - {title: "MITRE ATT&CK · Cloud matrix", url: "https://attack.mitre.org/matrices/enterprise/cloud/"}
---

## Before you start

A spreadsheet is enough for cases 2 and 3. Case 1 is JSON, the format CloudTrail uses: [jq](https://jqlang.org/) helps. The columns of cases 2 and 3 are simplified, real exports have more fields.

| Case | File | Level | Time |
|---|---|---|---|
| 1. The key that travelled | [cloud-1-cloudtrail.json](../exercises/cloud-1-cloudtrail.json) | Medium | 30 min |
| 2. The code on the phone | [cloud-2-entra.csv](../exercises/cloud-2-entra.csv) | Medium | 25 min |
| 3. The backup that read too much | [cloud-3-gcp-audit.csv](../exercises/cloud-3-gcp-audit.csv) | Easy | 20 min |

## Case 1: the key that travelled

One day of CloudTrail events. The first sign is a bill: large machines in a region nobody uses.

```bash run
jq -r '.Records[] | [.eventTime, .userIdentity.userName, .eventName, .awsRegion, .sourceIPAddress, .errorCode // "ok"] | @tsv' cloud-1-cloudtrail.json
```

1. Which access is stolen, and from which address is it used?
2. What does the attacker create to keep access?
3. Which action hides what comes next?
4. How many machines really start, and where?

<details><summary>Answers</summary>
<ol>
<li>The key of <code>clx-app</code>, used from <code>203.0.113.77</code> from 13:41:00 UTC. The application itself always comes from <code>192.0.2.15</code>.</li>
<li>A user, <code>support-sync</code>, with the <code>AdministratorAccess</code> policy and its own access key.</li>
<li><code>StopLogging</code> on the trail <code>clx-trail</code>.</li>
<li>4 in <code>ap-southeast-1</code>. The 8 other attempts fail on the instance limit.</li>
</ol>
<p>Why can you still see the machines after logging stopped? In this file, we read the event history. CloudTrail keeps it for management events even when a trail is stopped.</p>
<p>What to do in real life: disable both keys, remove <code>support-sync</code>, stop the machines in every region, restart the trail, then find where the key of <code>clx-app</code> leaked. Changing that key alone would have left the attacker inside.</p>
</details>

## Case 2: the code on the phone

Entra ID sign-ins and changes. A user says: "I typed a code to join a meeting, then nothing happened." The help desk reset the password.

1. Which account, when, and from where?
2. MFA was satisfied. Why did it not help?
3. What does the attacker set up in the next 15 minutes?
4. Was the password reset enough?

<details><summary>Answers</summary>
<ol>
<li><code>user09@cyberlabx.lab</code>, at 09:18:00 UTC, from <code>198.51.100.140</code> (NL). All other sign-ins come from <code>192.0.2.40</code>.</li>
<li>Device code phishing: the user typed the attacker's code on the real sign-in page and approved MFA. The attacker's device received the session.</li>
<li>A registered device, <code>DESKTOP-8842</code>, a consent for the application <code>Mail Backup Pro</code> to read mail, and an inbox rule that hides messages with the word "invoice".</li>
<li>No. After the reset at 10:48 UTC, the application still signs in 6 times. It has its own access.</li>
</ol>
<p>What to do in real life: revoke the sessions, remove the consent and the application, delete the device and the inbox rule, then reset the password. Block the device code flow with Conditional Access for everyone who does not need it.</p>
</details>

## Case 3: the backup that read too much

Google Cloud audit logs, with Data Access logs on.

1. Which service account is stolen first, and which one is used next?
2. Which action links the two?
3. What is taken, and how many files?
4. What did the attacker try without success?

<details><summary>Answers</summary>
<ol>
<li><code>ci-build</code> first, from <code>198.51.100.201</code> at 11:52:00 UTC, then <code>backup</code>.</li>
<li><code>CreateServiceAccountKey</code>: <code>ci-build</code> creates a key for <code>backup</code>. It had the right to do so, which a build account does not need.</li>
<li>37 database dumps from the bucket <code>clx-backup</code>.</li>
<li>To change the permissions of the bucket <code>clx-hr-archive</code>. The answer is <code>PERMISSION_DENIED</code>.</li>
</ol>
<p>What to do in real life: delete the new key, disable the keys of <code>ci-build</code>, treat the 37 dumps as leaked, and block key creation with an <a href="../harden/gcp-hardening.html">organization policy</a>. Without Data Access logs, question 3 would have no answer.</p>
</details>

## Go further

- Turn these cases into alerts with [Sigma rules for cloud logs](../harden/sigma-cloud-rules.html).
- Network and Windows cases: [PCAP and log exercises](pcap-and-log-exercises.html).
