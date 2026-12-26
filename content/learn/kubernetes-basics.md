---
title: "Kubernetes security basics"
summary: "Pods, namespaces, RBAC and secrets: what they are and the first settings to check."
tldr: "Limit who can do what with RBAC, run pods without root, restrict traffic between pods and protect secrets."
verified: 2026-12-26
sources:
  - {title: "Kubernetes · Security", url: "https://kubernetes.io/docs/concepts/security/"}
  - {title: "Kubernetes · Pod Security Standards", url: "https://kubernetes.io/docs/concepts/security/pod-security-standards/"}
---

## Building blocks

| Item | What it is | Secure it |
|---|---|---|
| API server | Entry point for every action | Do not expose it openly; use strong authentication |
| Namespace | Logical separation | One per team or application, with its own rights |
| RBAC | Who may do what | No cluster-admin for applications |
| Pod | Running containers | Apply the restricted Pod Security Standard |
| NetworkPolicy | Traffic filter between pods | Deny by default, then allow |
| Secret | Sensitive values | Encrypt at rest, restrict read access |

## First checks

```bash run
kubectl get clusterrolebindings -o wide
kubectl auth can-i --list
kubectl get networkpolicy -A
```

## Pitfalls

- A Secret is only encoded in base64, not encrypted, unless encryption at rest is enabled.
- Without a network plugin that enforces them, NetworkPolicies do nothing.
