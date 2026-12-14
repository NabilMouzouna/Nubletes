# 0005 — Sealed Secrets for secrets in Git

Status: Accepted (2026-12-14)

## Context
The repo is public, yet the cluster needs secrets (Cloudflare token, Discord webhook,
S3 credentials). Plain Kubernetes Secrets are only base64 and must never be committed.

## Options
A. Sealed Secrets: encrypt with the cluster's public key; only the controller can decrypt.
B. SOPS (+ age) with an Argo CD plugin: encrypt files, decrypt at sync time.
C. External Secrets Operator + a secret store (Vault, a cloud service).
D. Create secrets by hand with kubectl (not in Git, not reproducible).

## Decision
A. Controller `sealed-secrets` chart 2.22.0 (v0.41.2), deployed by Argo CD from
`gitops/argocd/sealed-secrets.yaml`, in `kube-system` as `sealed-secrets-controller`
(the names `kubeseal` expects). Requests: 10m CPU / 32Mi memory.
Seal with: `kubectl create secret generic NAME -n NS --from-literal=k=v --dry-run=client -o yaml | kubeseal --format yaml > NAME-sealed.yaml`
Default "strict" scope: a sealed file only works for that name and namespace.

## Consequences
+ One small controller, no external service, nothing to run besides it.
+ Encrypted files are safe in a public repo; the GitOps flow stays the same.
- The controller's private key is the one thing to protect. Lose it and every sealed
  file is unreadable (re-seal everything); leak it and every sealed file is exposed.
  A copy is kept outside the repo, owner-only readable, never committed.
- Rebuilding the cluster means restoring that key first, or re-sealing all secrets.
- The key is rotated by the controller every 30 days (old keys stay for decryption).
  The backup must be refreshed after rotation.
