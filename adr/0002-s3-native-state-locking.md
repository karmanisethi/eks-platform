# 0002. S3 remote state with native S3 locking (DynamoDB rejected)

- **Status:** Accepted
- **Date:** 2026-12-11

## Context

Terraform state is the only record of what this repo has built. Lose it and
nothing can be updated or destroyed except by hand. It has to live off the
build machine (p1-devbox is disposable), be versioned so a bad write can be
rolled back, be encrypted because state can hold secrets in plain text, and be
locked so two runs never write at once.

Constraints: one engineer, a total AWS budget under $15, and a public repo, so
nothing committed may contain the account ID. The bucket must also exist before
any environment can use it, which is a chicken-and-egg problem.

## Decision

One S3 bucket holds state for every environment, one key per environment. It
is versioned, encrypted with SSE-S3, fully blocked from public access,
owner-enforced, HTTPS-only, and protected with `prevent_destroy`. Locking uses
Terraform's native `use_lockfile = true`, which writes a `.tflock` object next
to the state with an S3 conditional write.

`terraform/bootstrap` is applied once with local state, then migrated into the
bucket it created (`terraform init -migrate-state`). The bucket name carries a
random suffix instead of the account ID.

## Alternatives considered

| Option | Why not |
|---|---|
| S3 + DynamoDB lock table | The long-standing pattern, and the one most tutorials still show. It adds a second resource to create, secure and remember at teardown, and Terraform now deprecates the DynamoDB arguments in favour of native locking. No benefit for a single engineer. |
| HCP Terraform (Terraform Cloud) | Free locking and remote runs, but state moves outside the AWS account, adds a second login and token, and hides the mechanics this project exists to show. |
| Local state on p1-devbox | No locking, and the state dies with the instance. |
| SSE-KMS with a customer-managed key | About $1 a month per key plus key policy work. The state holds no secrets today that a key's extra access control would protect. Trivy's HIGH finding for this (AVD-AWS-0132) is ignored inline, with the reason next to it. |

## Consequences

Easy: one bucket serves dev, staging and prod. There is no lock table to
forget during cleanup, and a held lock is visible as a `.tflock` object in the
bucket.

Hard: a killed apply still leaves a stale lock, cleared with
`terraform force-unlock <LOCK_ID>`. The bootstrap's own state lives inside the
bucket it manages, so deleting the bucket is a deliberate manual job: remove
`prevent_destroy`, empty every object version, then destroy.

Reversing: add an HCP Terraform workspace or a DynamoDB table and run
`terraform init -migrate-state` again. The signal to do it would be several
people or pipelines applying to the same environment and needing run history
or policy checks that S3 alone does not give.
