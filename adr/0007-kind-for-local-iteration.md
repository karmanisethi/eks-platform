# 0007. kind for local iteration, real EKS only for evidence

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

A real cluster costs about $0.35 an hour with its nodes and NAT gateway, and
takes a long time to create and destroy. The whole project has a budget under
$15 and allows under six hours of cluster time.

## Decision

Kubernetes manifests are rehearsed on kind, on the same Kubernetes minor
version as EKS. The real cluster is used only to prove what kind cannot.

## Alternatives considered

| Option | Why not |
|---|---|
| Iterate on EKS | Most realistic, but every mistake is paid for by the hour. |
| minikube or k3d | Both would work. kind runs upstream Kubernetes in containers, and its node images are published per version, which makes matching EKS simple. |
| Static validation only | Free and fast, but it cannot show whether ArgoCD syncs or whether pods start. |

## Consequences

Easy: the ArgoCD install, the app of apps and its teardown were all proven at
no cost. NodePool and EC2NodeClass were checked against Karpenter's real CRDs.

Hard: kind has no AWS behind it. Karpenter launching nodes, Pod Identity, and
the VPC CNI can only be proven on EKS, so a separate root app leaves Karpenter
out of the rehearsal.

Reversing: nothing depends on kind. The signal would be spending most of the
debugging time on AWS behaviour that kind cannot show.
