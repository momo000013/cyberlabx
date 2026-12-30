---
title: "Google Cloud hardening"
summary: "Organization policies, service account keys, public buckets, firewall rules and audit logs on Google Cloud: the checks and the settings, with gcloud commands."
tldr: "Block new service account keys and public buckets with organization policies, remove the Editor role from default service accounts, and turn on Data Access logs where the sensitive data is."
verified: 2026-12-29
attack: [T1078.004, T1098.001]
sources:
  - {title: "Google Cloud · Security baseline constraints", url: "https://docs.cloud.google.com/organization-policy/manage-baseline-constraints"}
  - {title: "Google Cloud · Preventative controls", url: "https://docs.cloud.google.com/architecture/blueprints/security-foundations/preventative-controls"}
  - {title: "Google Cloud · Public access prevention", url: "https://docs.cloud.google.com/storage/docs/public-access-prevention"}
  - {title: "Google Cloud · Cloud Audit Logs", url: "https://docs.cloud.google.com/logging/docs/audit"}
---

New to Google Cloud? Start with [Google Cloud security basics](../learn/gcp-security-basics.html).

## Older organizations need a check

Google applies a set of security policies to every organization created on or after 3 May 2024. An older organization does not have them unless someone added them. Look at yours first:

```bash run
gcloud organizations list
gcloud org-policies list --organization=123456789012
```

## What to lock

| Control | Policy or setting | Order |
|---|---|---|
| No new service account keys | `iam.managed.disableServiceAccountKeyCreation` | 1 |
| No public buckets | `storage.publicAccessPrevention` | 2 |
| Permissions by IAM only on buckets | `storage.uniformBucketLevelAccess` | 3 |
| No Editor role for default service accounts | `iam.automaticIamGrantsForDefaultServiceAccounts` | 4 |
| No SSH or RDP open to the internet | Firewall rules, and Identity-Aware Proxy for access | 5 |
| Data Access logs on sensitive services | Audit log configuration of the project | 6 |

## Check a project (read only)

```bash run
gcloud config set project clx-prod-01
gcloud projects get-iam-policy clx-prod-01 --flatten="bindings[].members" --filter="bindings.role:(roles/owner roles/editor)" --format="table(bindings.role, bindings.members)"
gcloud iam service-accounts list
gcloud iam service-accounts keys list --iam-account=app@clx-prod-01.iam.gserviceaccount.com --managed-by=user
gcloud storage buckets list --format="table(name, public_access_prevention, uniform_bucket_level_access)"
gcloud compute firewall-rules list --filter="direction=INGRESS AND sourceRanges:(0.0.0.0/0)" --format="table(name, network, allowed[].map().firewall_rule().list())"
```

Any key in the `keys list` answer was created by a person. Each one is a password in a file: find who uses it.

## Block new keys and public buckets

This needs the Organization Policy Administrator role. Save as `no-sa-keys.yaml`:

```yaml extract
name: organizations/123456789012/policies/iam.managed.disableServiceAccountKeyCreation
spec:
  rules:
    - enforce: true
```

```bash run
gcloud org-policies set-policy no-sa-keys.yaml
gcloud org-policies describe iam.managed.disableServiceAccountKeyCreation --organization=123456789012
```

Do the same with `storage.publicAccessPrevention`. For a single bucket:

```bash run
gcloud storage buckets update gs://clx-data-01 --public-access-prevention --uniform-bucket-level-access
```

## Audit logs

Admin Activity logs are always on. Data Access logs are off by default for most services, so reads of your data leave no trace until you enable them. Turn them on for the services that hold sensitive data first, because the volume has a cost.

See who created a key in the last 30 days:

```bash run
gcloud logging read 'protoPayload.methodName:"CreateServiceAccountKey"' --freshness=30d --format="table(timestamp, protoPayload.authenticationInfo.principalEmail, protoPayload.resourceName)"
```

## Pitfalls

- The key policy stops new keys only. Existing keys keep working until you delete them.
- A policy set on the organization applies to every project. Test it on one project or folder.
- Removing Editor from a default service account can stop virtual machines or builds that rely on it. Give the exact role first.

Next: [audit cloud identities](cloud-iam-audit.html) and [detect cloud attacks with Sigma](sigma-cloud-rules.html).
