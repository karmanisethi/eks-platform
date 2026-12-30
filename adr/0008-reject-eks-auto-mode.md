# 0008. Reject EKS Auto Mode

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

EKS Auto Mode hands node provisioning, core networking, storage, load balancing
and Pod Identity to AWS. For many teams it is the shortest path to a working
cluster.

This repo is a demo platform with a total AWS budget under $15 and a cluster
that lives for a few hours. Its purpose is to show how those pieces are built
and connected, so hiding them defeats the point.

## Decision

Run a standard EKS cluster. Terraform owns the system node group, the four core
add-ons and the access entries, and Karpenter handles workload nodes.

## Alternatives considered

| Option | Why not |
|---|---|
| EKS Auto Mode | The sensible default for a small team that wants less to run. It adds a management fee on top of the EC2 price for every node, limits control over the node image and node access, and hides the IAM, add-on and node decisions this repo documents. |
| Managed node groups only | Fewer moving parts, but capacity is tied to fixed instance types, and there is no fast path to spot nodes that fit the pending pods. Kept for the system nodes only. |
| Fargate | No nodes to manage, but DaemonSets do not run on it, which rules out the Pod Identity agent this platform relies on. |

## Consequences

Easy: every role, add-on version and node setting is visible in code and can be
changed on its own.

Hard: upgrades are our job. The control plane, each pinned add-on and the nodes
have to move together, and the install order matters. The network add-on has to
exist before the first node, and CoreDNS has to come after it.

Reversing: Auto Mode can be enabled on an existing cluster, then workloads
moved over and the node group and Karpenter removed. The signal to do it would
be a team spending more time on node and add-on upgrades than the fee costs.
