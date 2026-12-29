---
title: "Google Cloud security basics"
summary: "Projects, IAM, firewall rules and audit logs: the first security settings on Google Cloud."
tldr: "Give roles to groups at the smallest level, avoid service account keys, restrict firewall rules and keep audit logs."
verified: 2026-12-26
sources:
  - {title: "Google Cloud · IAM overview", url: "https://cloud.google.com/iam/docs/overview"}
  - {title: "Google Cloud · Audit logs", url: "https://cloud.google.com/logging/docs/audit"}
---

## Building blocks

| Item | What it is | Secure it |
|---|---|---|
| Project | Resource and rights boundary | One per application and environment |
| IAM binding | Who may do what | Avoid the basic Owner and Editor roles |
| Service account | Identity of an application | Avoid downloadable keys |
| Firewall rule | Traffic filter | No SSH or RDP from anywhere |
| Audit logs | Record of actions | Export and keep them |

## First checks

```bash run
gcloud auth list
gcloud projects get-iam-policy PROJECT_ID
gcloud compute firewall-rules list
```

## Pitfalls

- Default service accounts often have broad rights.
- Data access audit logs are mostly off by default.

Go further: [Google Cloud hardening](../harden/gcp-hardening.html) and [audit cloud identities](../harden/cloud-iam-audit.html).
