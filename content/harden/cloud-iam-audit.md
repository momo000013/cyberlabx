---
title: "Audit cloud identities (AWS, Entra ID, Google Cloud)"
summary: "One method and the commands to review people, applications and keys in AWS, Microsoft Entra ID and Google Cloud: who is admin, which secrets are old, who has access from outside."
tldr: "Answer five questions in each cloud: who is admin, who has no MFA, which keys are old, which applications hold strong rights, who comes from outside. Read only, one hour per cloud."
verified: 2026-12-29
attack: [T1078.004, T1098.001]
sources:
  - {title: "AWS · IAM security best practices", url: "https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html"}
  - {title: "AWS CLI · get-account-authorization-details", url: "https://docs.aws.amazon.com/cli/latest/reference/iam/get-account-authorization-details.html"}
  - {title: "Microsoft Learn · Best practices for Azure RBAC", url: "https://learn.microsoft.com/en-us/azure/role-based-access-control/best-practices"}
  - {title: "Microsoft Learn · Azure identity management best practices", url: "https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices"}
  - {title: "Google Cloud · Best practices for service accounts", url: "https://docs.cloud.google.com/iam/docs/best-practices-service-accounts"}
---

The idea behind IAM is on [this page](../learn/iam.html). Here is how to check it. All commands only read.

## The five questions

| Question | Good answer |
|---|---|
| Who is administrator? | A short list of named people, plus emergency accounts that are tested |
| Who has no MFA? | Nobody |
| Which keys and secrets are old? | None without an owner and an end date |
| Which applications have strong rights? | Each one is known, with an owner |
| Who comes from outside? | Guests and partner accounts with a reason and a review date |

## AWS

```bash run
aws iam list-entities-for-policy --policy-arn arn:aws:iam::aws:policy/AdministratorAccess
aws iam generate-credential-report
aws iam get-credential-report --query Content --output text | base64 -d > credentials.csv
aws iam get-account-authorization-details > iam-full.json
aws accessanalyzer list-analyzers
```

- `list-entities-for-policy` shows only that AWS policy. A policy written in-house with `"Action": "*"` gives the same power: search for it in `iam-full.json`.
- In `credentials.csv`, sort by `access_key_1_last_rotated` and look for `mfa_active` set to `false` on people with a password.
- In the trust policy of each role, an account number that is not yours is an outside access.

## Microsoft Entra ID and Azure

```bash run
az role assignment list --all --query "[?roleDefinitionName=='Owner'].{who:principalName, type:principalType, scope:scope}" -o table
az ad user list --filter "userType eq 'Guest'" --query "[].{name:displayName, mail:mail}" -o table
az ad app list --all --query "[].{app:displayName, id:appId, secretEnds:passwordCredentials[].endDateTime}" -o json
```

Entra directory roles are separate from Azure roles: an account can be Global Administrator without being owner of anything in Azure. List them with Microsoft Graph PowerShell:

```powershell run
Connect-MgGraph -Scopes "RoleManagement.Read.Directory"
$role = Get-MgDirectoryRole -Filter "displayName eq 'Global Administrator'"
Get-MgDirectoryRoleMember -DirectoryRoleId $role.Id | ForEach-Object { $_.AdditionalProperties.userPrincipalName }
```

With Privileged Identity Management, people who can activate the role do not appear in this list. Check the eligible assignments in the Entra portal as well.

For MFA, use our script [Get-ClxM365MfaStatus](../scripts/get-clxm365mfastatus.html).

## Google Cloud

```bash run
gcloud organizations get-iam-policy 123456789012 --flatten="bindings[].members" --format="table(bindings.role, bindings.members)"
gcloud asset search-all-iam-policies --scope=organizations/123456789012 --query="policy:(roles/owner OR roles/editor)" --format="table(resource, policy.bindings.role)"
gcloud iam service-accounts keys list --iam-account=app@clx-prod-01.iam.gserviceaccount.com --managed-by=user
```

`allUsers` means the whole internet and `allAuthenticatedUsers` means any Google account. Both should be rare and wanted.

## Write the result

One line per finding is enough.

| Finding | Risk | Action | Owner | By |
|---|---|---|---|---|
| Key of `clx-app` is 900 days old, last used yesterday | A leak would go unnoticed | Move to a role | Application team | 2 weeks |
| Guest is owner of a subscription | Outside control of resources | Give Reader | Cloud team | Today |

## Pitfalls

- Do not delete an account or a key on the day you find it. Disable it, wait, then delete.
- An unused strong right is still a risk. Remove it first, because nobody will miss it.
- Emergency accounts look like unused administrators. Know them before you clean up.
