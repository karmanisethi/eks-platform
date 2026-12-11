# eks-platform

Production-shaped EKS platform built with Terraform, GitOps and Karpenter.
Developed locally on kind, applied once to real AWS to prove it works, then
destroyed.

[![ci](https://github.com/karmanisethi/eks-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/karmanisethi/eks-platform/actions/workflows/ci.yml)
[![terraform](https://img.shields.io/badge/terraform-%3E%3D1.5.7-7B42BC)](https://developer.hashicorp.com/terraform)
[![kubernetes](https://img.shields.io/badge/kubernetes-1.35-326CE5)](https://kubernetes.io)
[![license](https://img.shields.io/badge/license-MIT-green)](./LICENSE)

<!-- PART 9: architecture.png goes here, above everything else. Most readers
     will look at the diagram and nothing else. -->

> **Status:** in progress. Part 1 of 9 (repo skeleton) complete.

---

## What this is

A three-environment EKS platform where every layer is explicit and every
non-obvious choice is written down as an ADR.

- **Network** — 3 AZs, public and private subnets, one NAT gateway in dev and
  one per AZ in prod ([ADR 0006](./adr/0006-nat-asymmetry-dev-prod.md))
- **Cluster** — hand-written `aws_eks_cluster`, access entries rather than the
  retired `aws-auth` ConfigMap, a small managed node group for system
  workloads only
- **Identity** — EKS Pod Identity as the default, IRSA kept for the one case
  that still needs it, node instance roles never
  ([ADR 0003](./adr/0003-pod-identity-default-irsa-exception.md))
- **Compute** — Karpenter, spot primary with on-demand fallback, consolidation
  on, 30-day node expiry
- **Delivery** — ArgoCD app-of-apps with sync waves

## Quickstart

Tested on WSL2 Ubuntu, macOS and Linux. No AWS account needed for steps 1–4.

```bash
git clone https://github.com/karmanisethi/eks-platform.git
cd eks-platform
chmod +x scripts/*.sh

make check-tools        # tells you exactly what is missing
make kind-up            # local cluster, free
make argocd-install
make argocd-ui          # https://localhost:8080

make lint               # same checks CI runs
```

Then, only when you want real infrastructure:

```bash
make tf-init ENV=dev
make tf-plan ENV=dev
make destroy ENV=dev CONFIRM=dev   # verify this works BEFORE applying
make evidence-apply ENV=dev        # times the apply, writes docs/evidence/
```

Run `make` with no arguments for the full target list.

## Cost

The whole thing is designed to be provable for under $15.

| Item | Cost |
|---|---|
| EKS control plane, standard support | $0.10/hr |
| EKS control plane on an out-of-support version | $0.60/hr — never do this |
| Managed node group + Karpenter spot, ~6 hrs | ~$1–3 |
| NAT gateway, ~6 hrs | ~$0.30 plus data |
| Everything on kind | $0 |

Non-negotiables:

1. AWS Budget with a $20 alert, set before the first apply
2. `make destroy` verified working before the first apply, not after
3. `make nat-check` after every destroy — an orphaned NAT gateway is the
   classic surprise bill
4. Cost Explorer checked the morning after any real apply

## Layout

```
.github/workflows/ci.yml    fmt, validate, tflint, trivy, actionlint
adr/                        11 decision records
docs/                       architecture diagram, runbook, INTERVIEW.md
docs/evidence/              timings and snapshots from real runs
kubernetes/argocd/          app-of-apps root and child applications
kubernetes/workloads/       sample app used for the rollback demo
local/kind-config.yaml      free local cluster mirroring the EKS topology
scripts/pin-actions.sh      rewrites CI action tags to immutable SHAs
terraform/bootstrap/        state bucket and lock table, run once
terraform/modules/          network, eks, workload-identity, karpenter
terraform/envs/             dev, staging, prod
```

## Decisions

Every non-obvious choice is in [`adr/`](./adr/README.md). The ones worth
reading first:

- [0003](./adr/0003-pod-identity-default-irsa-exception.md) — why Pod Identity
  displaced IRSA as the default, and the case where it still cannot
- [0008](./adr/0008-reject-eks-auto-mode.md) — why EKS Auto Mode was rejected
  even though it would have removed half this repo
- [0011](./adr/0011-pin-ci-actions-to-shas.md) — why CI actions are pinned to
  SHAs and Trivy runs as a pinned container

## Teardown

```bash
make destroy ENV=dev CONFIRM=dev
make nat-check
make kind-down
```

<!-- PART 9 TODO: screenshots of ArgoCD synced, Karpenter provisioning a spot
     node, kubectl get nodes; measured apply time; asciinema cast -->

## License

MIT. See [LICENSE](./LICENSE).
