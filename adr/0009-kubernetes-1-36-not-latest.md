# 0009. Kubernetes 1.36, deliberately not the newest

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

EKS gives each Kubernetes version about 14 months of standard support. After
that the control plane costs $0.60 an hour instead of $0.10. On the date of
this decision three versions were in standard support:

| Version | On EKS since | Standard support ends |
|---|---|---|
| 1.35 | 2026-01-27 | 2027-03-27 |
| 1.36 | 2026-06-02 | 2027-08-02 |
| 1.37 | 2026-10-01 | 2027-12-01 |

The version also has to work with Karpenter, which needs 1.13 or later for
Kubernetes 1.36 and 1.15 or later for 1.37.

## Decision

Run Kubernetes 1.36, with the upgrade policy set to `STANDARD` so the cluster
can never drift into extended support pricing. Add-on versions are pinned to
the EKS defaults for 1.36.

## Alternatives considered

| Option | Why not |
|---|---|
| 1.35 | The original plan for this repo. By the time the cluster was built it had under three months of standard support left, so it would have needed an upgrade almost at once. |
| 1.37 | AWS recommends the latest version for new clusters, and it has the longest support. It had been on EKS for only three months, and nothing here needs a 1.37 feature. |

## Consequences

Easy: seven months of standard support, and tooling that has had time to catch
up with the release.

Hard: this decision expires. With `STANDARD`, AWS upgrades the control plane
automatically once standard support ends, so a long-lived cluster would need a
planned upgrade to 1.37 before 2027-08-02.

Reversing: moving up means changing one version number and the four pinned
add-on versions in the environment. The signal is a needed feature, or three
months left on standard support.
