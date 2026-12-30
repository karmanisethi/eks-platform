# 0006. One NAT gateway in dev, one per AZ in prod

- **Status:** Accepted
- **Date:** 2026-12-31

## Context

Nodes sit in private subnets and need a NAT gateway to reach the internet. A
NAT gateway lives in one availability zone and costs about $0.045 an hour, plus
the same again for every GB that passes through it.

Dev exists for a few hours at a time on a small budget. Prod would be expected
to survive losing a zone.

## Decision

`modules/network` has one switch, `single_nat_gateway`. Dev and staging set it
to true and share one gateway. Prod sets it to false and gets one per zone.

Dev is the only environment that has been applied. Staging and prod are code
with a verified plan.

## Alternatives considered

| Option | Why not |
|---|---|
| One per AZ everywhere | Environments match exactly, but dev would pay about $0.135 an hour instead of $0.045 for resilience it does not need. |
| One gateway everywhere | Cheapest, but losing that zone would cut outbound access for every node in prod, and traffic from the other zones pays cross-zone charges. |
| NAT instance | Cheaper per hour, but it is a server to patch and monitor, with lower throughput. |
| VPC endpoints only | Removes NAT for AWS services, but images and packages from outside AWS still need a way out. |

## Consequences

Easy: the cost of dev stays low, and the difference is one visible line.

Hard: dev does not behave like prod when a zone fails, so that case cannot be
tested in dev.

Reversing: change the switch and apply. Outbound connections drop briefly while
routes move. The signal in dev would be needing to test zone failure.
