# 0004 — One root Argo CD Application (app of apps)

Status: Accepted (2026-12-14)

## Context
Each new app needed a manual `kubectl apply` of its Argo CD Application file.
Git should be the only input to the cluster.

## Options
A. Keep applying Application files by hand.
B. One root Application watching a folder of Application files (app of apps).
C. An ApplicationSet that generates Applications from folders or a list.

## Decision
B. `gitops/bootstrap/root.yaml` is installed once by `ansible/argocd.yml` (k3s
manifests folder). It watches `gitops/argocd/` on `main`, with automated sync,
prune and self-heal. It lives outside the folder it watches so it does not manage
itself. To add an app: commit an Application file to `gitops/argocd/` and push.

## Consequences
+ Adding an app is a Git push; no kubectl.
+ Simple to read: one file per app, no templating.
- Argo CD polls Git every ~3 minutes, so a push takes up to ~3 min to appear
  (a webhook would make it instant, but needs a public endpoint; not needed now).
- Removing an Application file deletes the Application object only. Its workloads
  and namespace stay, because child apps have no deletion finalizer. This is on
  purpose: deleting data should be a separate, deliberate step. Add
  `resources-finalizer.argocd.argoproj.io` to a child app if it should cascade.
- Deleting the root object leaves the child apps running (no finalizer on root).
- ApplicationSet (C) can be added later if we have many near-identical apps.
