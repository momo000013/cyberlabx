---
title: "AWS security basics"
summary: "Accounts, IAM, security groups and CloudTrail: the first security settings on Amazon Web Services."
tldr: "Lock the root user, use roles instead of long-lived keys, block public storage and keep CloudTrail on."
verified: 2026-12-26
sources:
  - {title: "AWS · IAM security best practices", url: "https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html"}
  - {title: "AWS · CloudTrail user guide", url: "https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-user-guide.html"}
---

## Building blocks

| Item | What it is | Secure it |
|---|---|---|
| Root user | Full control of the account | MFA, no access keys, not used daily |
| IAM role | Temporary rights | Prefer roles to users with keys |
| Security group | Traffic filter | No management ports open to 0.0.0.0/0 |
| S3 bucket | Object storage | Keep Block Public Access on |
| CloudTrail | Record of API calls | All regions, protected log storage |

## First checks

```bash run
aws sts get-caller-identity
aws iam get-account-summary
aws cloudtrail describe-trails
```

## Pitfalls

- Access keys pasted into code repositories are a common way in.
- Check every region: resources can be created where you never look.

Go further: [AWS account hardening](../harden/aws-hardening.html) and [audit cloud identities](../harden/cloud-iam-audit.html).
