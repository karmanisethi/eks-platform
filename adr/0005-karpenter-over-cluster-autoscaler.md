# 0005. Karpenter, not Cluster Autoscaler

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

Workload nodes should appear when pods need them, run on spot capacity where
possible, and disappear when idle. The budget is small, so an idle or oversized
node is a real cost, and so is a runaway scale-up.

## Decision

Karpenter launches workload nodes. A small managed node group runs the cluster
services, including Karpenter itself, so Karpenter never manages the node it
runs on. One NodePool allows spot and on-demand, limits sizes to 2 or 4 vCPUs,
and stops at 8 vCPUs in total.

## Alternatives considered

| Option | Why not |
|---|---|
| Cluster Autoscaler | Proven, and works on many clouds. On AWS it scales node groups that must be defined in advance, so covering many spot instance types means maintaining many groups. |
| EKS Auto Mode | Runs Karpenter for you. Rejected in ADR 0008. |
| Fixed node group | Simplest, but pays for peak capacity all the time. |

## Consequences

Easy: Karpenter picks an instance that fits the pending pods, falls back to
on-demand when spot is short, and repacks pods onto fewer nodes.

Hard: Terraform does not know about nodes Karpenter launches. They have to be
removed before `terraform destroy`, by deleting the NodePool and waiting for
its NodeClaims to go. Spot nodes can be reclaimed at two minutes' notice, so
workloads must tolerate restarts.

Reversing: add managed node groups for the workloads, install Cluster
Autoscaler and delete the NodePool. The signal would be needing one autoscaler
across several clouds.
