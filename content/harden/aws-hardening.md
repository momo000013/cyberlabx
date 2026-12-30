---
title: "AWS account hardening"
summary: "Eight controls for an AWS account, each with the command that checks it and the command that sets it: root user, keys, public storage, logs, instance metadata and open ports."
tldr: "Protect the root user, remove old access keys, block public S3 access for the whole account, log every region, require IMDSv2. Check first, change second."
verified: 2026-12-29
attack: [T1078.004, T1098.001, T1580]
sources:
  - {title: "AWS · IAM security best practices", url: "https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html"}
  - {title: "AWS · Credential reports", url: "https://docs.aws.amazon.com/IAM/latest/UserGuide/credential-reports.html"}
  - {title: "AWS CLI · s3control put-public-access-block", url: "https://docs.aws.amazon.com/cli/latest/reference/s3control/put-public-access-block.html"}
  - {title: "AWS · CloudTrail user guide", url: "https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-user-guide.html"}
---

New to AWS? Start with [AWS security basics](../learn/aws-security-basics.html). Try the changes in a test account first: some of them can stop an application that relies on the old setting.

## The eight controls

| Control | Why | Order |
|---|---|---|
| MFA on the root user, no root access key | Root cannot be limited by IAM policies inside the account | 1 |
| No old access keys | A leaked key works until someone removes it | 2 |
| Public S3 access blocked for the account | One wrong bucket policy no longer exposes data | 3 |
| CloudTrail in all regions, log validation on | Without it, an attack leaves no usable trace | 4 |
| No management port open to the internet | SSH and RDP are scanned all day | 5 |
| IMDSv2 required | Makes it harder to steal the instance role through a web flaw | 6 |
| EBS encryption by default | Covers new disks without relying on people | 7 |
| GuardDuty and Access Analyzer on | Alerts on known attack patterns and on external access | 8 |

## Check everything (read only)

```bash run
aws iam get-account-summary --query "SummaryMap.{RootMFA:AccountMFAEnabled,RootKeys:AccountAccessKeysPresent}"
aws iam generate-credential-report
aws iam get-credential-report --query Content --output text | base64 -d > credentials.csv
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
aws s3control get-public-access-block --account-id "$ACCOUNT"
aws cloudtrail describe-trails --query "trailList[].{Name:Name,AllRegions:IsMultiRegionTrail,Validation:LogFileValidationEnabled}"
aws ec2 describe-security-groups --filters Name=ip-permission.cidr,Values=0.0.0.0/0 --query "SecurityGroups[].{Id:GroupId,Name:GroupName}"
aws ec2 get-ebs-encryption-by-default
aws guardduty list-detectors
aws accessanalyzer list-analyzers
```

The first line should show `RootMFA` 1 and `RootKeys` 0. The `ec2`, `guardduty` and `accessanalyzer` commands answer for one region only: repeat them with `--region` for each region you use. An error on `get-public-access-block` usually means that nothing is set for the account.

In `credentials.csv`, look at `access_key_1_last_rotated`, `access_key_1_last_used_date` and `mfa_active`.

## Set the safe defaults

These commands change the account. Check for public websites hosted on S3 before the first one.

```bash run
aws s3control put-public-access-block --account-id "$ACCOUNT" --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws ec2 enable-ebs-encryption-by-default
aws ec2 modify-instance-metadata-defaults --http-tokens required
aws guardduty create-detector --enable
aws accessanalyzer create-analyzer --analyzer-name clx-external-access --type ACCOUNT
```

All of them except the first apply to one region: repeat them in each region you use. `modify-instance-metadata-defaults` applies to new instances. For an existing one, first confirm that its software supports IMDSv2, then:

```bash run
aws ec2 modify-instance-metadata-options --instance-id i-0123456789abcdef0 --http-tokens required
```

## Retire an access key safely

1. Find where the key is used: `aws iam get-access-key-last-used --access-key-id <key id>`.
2. Move the application to a role, or to a new key.
3. Set the old key to inactive and wait a few days.
4. Delete it when nothing has broken.

```bash run
aws iam update-access-key --user-name clx-app --access-key-id AKIAIOSFODNN7EXAMPLE --status Inactive
```

## Pitfalls

- Buckets created before the account setting also become private: a public site served straight from S3 stops working.
- An organization policy can refuse these commands. The answer is then an access denied error, not a wrong command.
- GuardDuty has a cost after the trial. Check the price for your account size.

Next: [audit cloud identities](cloud-iam-audit.html) and [detect cloud attacks with Sigma](sigma-cloud-rules.html).
