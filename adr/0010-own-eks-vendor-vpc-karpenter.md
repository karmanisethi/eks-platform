# 0010. Hand-write EKS and identity, vendor VPC and Karpenter

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

Community Terraform modules exist for every layer of this platform. Using them
everywhere is quick but hides the parts most worth understanding. Writing
everything by hand means maintaining a lot of well-understood plumbing.

## Decision

Write the layers where the design decisions live, and vendor the plumbing.

| Layer | Approach |
|---|---|
| EKS cluster, nodes, add-ons, access entries | Hand-written, `modules/eks` |
| Pod Identity roles | Hand-written, `modules/workload-identity` |
| VPC | Wraps `terraform-aws-modules/vpc` 6.9.0, owns the subnet tags |
| Karpenter roles, queue and event rules | Wraps `terraform-aws-modules/eks` 21.31.0, Karpenter submodule |

Cluster access uses access entries only (`authentication_mode = "API"`). The
older `aws-auth` ConfigMap lives inside the cluster, so one bad edit can lock
everyone out. Access entries are AWS API objects that Terraform can manage.

## Alternatives considered

| Option | Why not |
|---|---|
| Community EKS module | The usual choice, and a good one for a team in a hurry. It has a very large set of inputs, and many of the decisions recorded here would become defaults nobody looked at. |
| Hand-write everything | The Karpenter controller policy and event rules change between releases. Tracking them by hand adds work and risk without adding insight. |

## Consequences

Easy: each hand-written module is short enough to read in one sitting, and
Dependabot raises updates for the vendored ones.

Hard: new EKS features have to be added by hand, and a vendored module update
needs its release notes read before merging.

Reversing: moving to the community EKS module means `moved` blocks or state
moves for every resource. The signal would be several teams needing options
this module does not offer.
