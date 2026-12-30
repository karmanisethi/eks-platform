# 0003. EKS Pod Identity by default, IRSA as a documented exception

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

Pods need AWS permissions of their own. Giving them to the node role would hand
the same access to every pod on that node. EKS offers two ways to map a
Kubernetes service account to an IAM role: IAM Roles for Service Accounts
(IRSA) and the newer EKS Pod Identity.

The dev cluster is destroyed and rebuilt often, so anything tied to one
specific cluster has to be recreated each time.

## Decision

Workloads use EKS Pod Identity, through `modules/workload-identity`. Each call
creates one role, one policy and one association for one service account.

IRSA is allowed only where the Pod Identity agent cannot run: Fargate and
Windows nodes. This platform uses neither, so no IRSA code ships with it.

## Alternatives considered

| Option | Why not |
|---|---|
| IRSA everywhere | The long-standing pattern, and it works on every node type. Each cluster needs its own OIDC provider, and each role's trust policy names that provider, so rebuilding a cluster means updating every role. |
| Permissions on the node role | No extra setup, but every pod on the node gets them. The launch template also sets the metadata hop limit to 1, so ordinary pods cannot reach the node role. |
| Access keys in Kubernetes secrets | Long-lived credentials to store, rotate and leak. |

## Consequences

Easy: the trust policy is the same for every role and names no cluster. The
mapping lives in the EKS API, so it is visible in one place.

Hard: every node must run the Pod Identity agent add-on, and applications need
an AWS SDK recent enough to support it.

Reversing: add an OIDC provider for the cluster, change the trust policy and
annotate the service account. The signal is a workload that has to run on
Fargate or Windows.
