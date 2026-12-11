# Architecture Decision Records

Each file records one decision, the alternatives that lost, and what the choice
costs. Format is in [`template.md`](./template.md).

The point of these is not documentation. It is that every one of them is a
question an interviewer can ask, and the answer is already written down.

| ADR | Decision | Status |
|---|---|---|
| [0001](./0001-terraform-over-cloudformation.md) | Terraform, not CloudFormation or CDK | Proposed |
| [0002](./0002-s3-native-state-locking.md) | S3 remote state with native S3 locking (DynamoDB rejected) | Proposed |
| [0003](./0003-pod-identity-default-irsa-exception.md) | EKS Pod Identity by default, IRSA as a documented exception | Proposed |
| [0004](./0004-argocd-app-of-apps.md) | ArgoCD app-of-apps with sync waves | Proposed |
| [0005](./0005-karpenter-over-cluster-autoscaler.md) | Karpenter, not Cluster Autoscaler | Proposed |
| [0006](./0006-nat-asymmetry-dev-prod.md) | One NAT gateway in dev, one per AZ in prod | Proposed |
| [0007](./0007-kind-for-local-iteration.md) | kind for local iteration, real EKS only for evidence | Proposed |
| [0008](./0008-reject-eks-auto-mode.md) | Reject EKS Auto Mode | Proposed |
| [0009](./0009-kubernetes-1-35-not-latest.md) | Kubernetes 1.35, deliberately not the newest | Proposed |
| [0010](./0010-own-eks-vendor-vpc-karpenter.md) | Hand-write EKS and identity, vendor VPC and Karpenter | Proposed |
| [0011](./0011-pin-ci-actions-to-shas.md) | Pin CI actions to commit SHAs, run Trivy as a pinned container | Proposed |

Status moves from Proposed to Accepted when the code that implements it lands.
