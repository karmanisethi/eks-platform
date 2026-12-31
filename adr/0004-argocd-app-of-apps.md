# 0004. ArgoCD app-of-apps with sync waves

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

The cluster is rebuilt often, so everything inside it has to come back from Git
without a list of manual commands. Order matters too: Karpenter has to be
running before its NodePool is useful, and the sample app needs a node that
Karpenter creates.

## Decision

One root Application points at `kubernetes/argocd/apps`, and each file there is
a child Application. Sync waves set the order: Karpenter, then its NodePool and
EC2NodeClass, then the sample app.

Terraform builds AWS resources and stops there. ArgoCD owns what runs in the
cluster. ArgoCD itself is installed once from a pinned manifest.

## Alternatives considered

| Option | Why not |
|---|---|
| Terraform Helm and Kubernetes providers | One tool for everything, but the providers need a live cluster at plan time, and changes made in the cluster are only noticed at the next plan. |
| ApplicationSet | Better when one app goes to many clusters. With one cluster and three apps it adds a templating layer for nothing. |
| Flux | Equally capable. ArgoCD's UI makes sync state and health easier to show and to debug. |
| kubectl apply from CI | Simple, but CI would need cluster credentials, and drift would go unnoticed. |

## Consequences

Easy: one `kubectl apply` brings back the whole cluster, and manual changes are
reverted automatically.

Hard: ArgoCD does not check the health of child Applications by default, so
waves would not wait for each other. A custom health check in `argocd-cm`
restores that. Teardown order matters as well: Karpenter's nodes have to go
while Karpenter is still running.

Reversing: the manifests are plain YAML and one Helm chart, so another tool can
apply them. The signal to move to ApplicationSet would be a second live cluster.
