---
title: "Azure Container Registry: who can really pull images"
summary: "The Azure Reader role can pull container images from a registry. Check who has it, keep secrets out of images, switch to repository permissions (ABAC) and restrict the network."
tldr: "On a classic registry, Reader, Contributor and Owner can all download your images, even when the role was given on the whole subscription. Review those roles, keep secrets out of images, and consider the ABAC repository permissions mode."
verified: 2026-12-24
sources:
  - {title: "SCRT blog · Azure Container Registry permissions: a security concern (Quentin Brusa, 13 Dec 2024)", url: "https://blog.scrt.ch/2024/12/13/understanding-azure-container-registry-permissions-a-security-concern/"}
  - {title: "Microsoft Learn · Azure built-in roles for containers", url: "https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/containers"}
  - {title: "Microsoft Learn · Troubleshoot registry login", url: "https://learn.microsoft.com/en-us/azure/container-registry/container-registry-troubleshoot-login-authn-authz"}
  - {title: "Microsoft Learn · Authentication required error in Azure Container Registry", url: "https://learn.microsoft.com/en-us/troubleshoot/azure/azure-container-registry/authentication-required"}
---

## The surprise

"Reader" sounds like "can see the settings". For a classic Azure Container Registry it also means **can download the images**. The reason is technical: pulling an image is the action `registries/pull/read`, and Reader is allowed every action that ends in `/read`.

Roles are inherited. A Reader on the **subscription** can therefore pull from every classic registry inside it. An auditor, a monitoring account or a supplier often has exactly that role.

An image is an archive: whoever pulls it can open it offline and read configuration files, internal addresses and any secret left inside.

## Two permission modes

| Registry mode | Owner, Contributor, Reader | Role that gives pull access |
|---|---|---|
| RBAC registry permissions (classic) | Can pull images | `AcrPull` is enough for a workload |
| RBAC registry + ABAC repository permissions | Manage or view the registry, **no access to image content** | `Container Registry Repository Reader`, can be limited to some repositories |

In ABAC mode, `AcrPull`, `AcrPush` and `AcrDelete` are no longer honoured. Assign the new roles first, or your clusters and pipelines stop pulling.

To see the mode: Azure portal, open the registry, **Properties**, **Role assignment permissions mode**.

## Check who has access

```bash run
# Read-only: every role assignment that applies to the registry, inherited ones included
ACR_ID=$(az acr show --name clxregistry --query id --output tsv)
az role assignment list --scope "$ACR_ID" --include-inherited \
  --query "[].{who:principalName, role:roleDefinitionName, scope:scope}" --output table
```

Look for: Reader given to a large group, external accounts, and any assignment whose scope is the whole subscription.

## Reduce the exposure

1. **Remove secrets from images.** Use Azure Key Vault and managed identities. A secret that was in an image must be changed: deleting it in a later layer leaves it in the earlier one.
2. **Give roles at the lowest scope**: resource group or resource, not subscription.
3. **Move to ABAC mode** when different teams share a registry.
4. **Use a dedicated subscription** for registries that hold sensitive images.
5. **Restrict the network**: private endpoint or selected networks only.
6. **Send the diagnostic logs** of the registry to Log Analytics, and watch pulls by people rather than by workloads.

## Pitfalls

- `az aks --attach-acr` does not support ABAC registries: assign the repository reader role to the cluster's kubelet identity yourself.
- Turning on the registry's admin user creates a shared password that bypasses this whole role design. Leave it off.
- A custom role with `*/read` behaves like Reader.

## Related scripts and tools

- Script [Get-ClxEntraAudit](../scripts/get-clxentraaudit.html): privileged roles in Entra ID.
- [Docker Engine hardening](docker-hardening.html), [Credentials in scripts](script-credentials.html), [Identity and access management](../learn/iam.html).

## Credit

Topic inspired by an article published on the [SCRT blog](https://blog.scrt.ch/2024/12/13/understanding-azure-container-registry-permissions-a-security-concern/) by Quentin Brusa. The ABAC mode and commands come from Microsoft's documentation.
