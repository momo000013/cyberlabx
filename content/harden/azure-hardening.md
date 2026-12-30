---
title: "Azure subscription hardening"
summary: "Check and lock an Azure subscription: owners, anonymous storage access, shared keys, open management ports, activity logs and Defender for Cloud, with Azure CLI commands."
tldr: "Keep few owners, stop anonymous access to storage, close SSH and RDP, send the activity log to a workspace. Identity comes first: Conditional Access and MFA are in the Microsoft 365 baseline."
verified: 2026-12-29
attack: [T1078.004, T1098.003]
sources:
  - {title: "Microsoft Learn · Azure identity management best practices", url: "https://learn.microsoft.com/en-us/azure/security/fundamentals/identity-management-best-practices"}
  - {title: "Microsoft Learn · Best practices for Azure RBAC", url: "https://learn.microsoft.com/en-us/azure/role-based-access-control/best-practices"}
  - {title: "Microsoft Learn · Security recommendations for Blob storage", url: "https://learn.microsoft.com/en-us/azure/storage/blobs/security-recommendations"}
  - {title: "Microsoft Learn · Prevent anonymous read access to storage", url: "https://learn.microsoft.com/en-us/azure/storage/blobs/anonymous-read-access-prevent"}
---

Sign-in protection for users (MFA, Conditional Access, legacy protocols) is in the [Microsoft 365 baseline](m365-baseline.html). This page covers the Azure resources behind it.

## What to lock

| Control | Why | Order |
|---|---|---|
| Few owners, no guest owners | An owner can give access to anyone | 1 |
| No anonymous blob access | A public container is readable by anyone who finds it | 2 |
| No shared key access where possible | An account key opens all the data and names nobody in the logs | 3 |
| No SSH or RDP open to the internet | Use Azure Bastion or a VPN | 4 |
| Activity log kept in a workspace | You need the history after an incident | 5 |
| Defender for Cloud recommendations reviewed | It lists the weak settings of your own resources | 6 |

## Check everything (read only)

```bash run
az account show --query "{name:name, id:id, tenant:tenantId}"
SUB=$(az account show --query id -o tsv)
az role assignment list --scope "/subscriptions/$SUB" --include-inherited --query "[?roleDefinitionName=='Owner' || roleDefinitionName=='User Access Administrator'].{who:principalName, type:principalType, role:roleDefinitionName, scope:scope}" -o table
az storage account list --query "[].{name:name, anonymous:allowBlobPublicAccess, sharedKey:allowSharedKeyAccess, tls:minimumTlsVersion, network:networkRuleSet.defaultAction}" -o table
az network nsg list --query "[].{nsg:name, rules:securityRules[?access=='Allow' && direction=='Inbound' && (sourceAddressPrefix=='*' || sourceAddressPrefix=='Internet')].{rule:name, port:destinationPortRange}}" -o json
az monitor diagnostic-settings subscription list --subscription "$SUB"
az security pricing list -o table
```

How to read the storage table:

- `anonymous` should be `False`. An empty value on an old account must be checked, not assumed safe.
- `sharedKey` empty means allowed.
- `network` set to `Allow` means reachable from any network, still with authentication.

## Lock storage

Anonymous access first. Check that no public website or download link depends on it.

```bash run
az storage account update --name clxstorage01 --resource-group CLX-RG --allow-blob-public-access false --min-tls-version TLS1_2
```

Shared keys next, only when every application uses Entra ID to read the data:

```bash run
az storage account update --name clxstorage01 --resource-group CLX-RG --allow-shared-key-access false
```

## Close a management port

```bash run
az network nsg rule update --resource-group CLX-RG --nsg-name clx-nsg --name allow-rdp --source-address-prefixes 203.0.113.10
```

Better: delete the rule and use Azure Bastion, so that no port is open at all.

## Keep the activity log

Azure keeps the activity log for 90 days. Send it to a Log Analytics workspace to keep it longer and to run detections on it.

```bash run
az monitor diagnostic-settings subscription create --name clx-activity --location westeurope --workspace "<workspace resource id>" --logs '[{"category":"Administrative","enabled":true},{"category":"Security","enabled":true},{"category":"Policy","enabled":true}]'
```

## Pitfalls

- An `Owner` at a management group is owner of every subscription below. The command above shows inherited rights for that reason.
- Turning off shared keys also breaks service SAS and account SAS links, and tools that still use the account key.
- A network rule on storage does not replace permissions. Keep both.

Next: [audit cloud identities](cloud-iam-audit.html) and [detect cloud attacks with Sigma](sigma-cloud-rules.html).
