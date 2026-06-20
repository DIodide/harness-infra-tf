# harness-infra-tf

Terraform for [Harness](https://harness.nz) infrastructure, with **Atlantis** for
pull-request-driven `plan`/`apply`.

This is the **basis** for managing Harness infra as code. The live resources
were created by hand; this repo models them so they can be adopted via
`terraform import` and managed going forward. Where a value is account-specific
(AMI, Cloudflare/AWS IDs, cert/secret ARNs), it's a variable with a
`*.tfvars.example` template — no secrets live in this repo or in state.

## Architecture it models

| Layer | What | Where |
| --- | --- | --- |
| Frontend | TanStack Start app on **Cloudflare Workers** (`harness-web`, `harness-web-staging`); deployed by the app repo's `wrangler` CI | `harness.nz`, `staging.harness.nz` |
| Backend | **FastAPI** (uvicorn) on a single **EC2** host — prod `:8000` (`/opt/harness-api`), staging `:8001` (`/opt/harness-api-staging`), systemd, local Redis | `backend.harness.nz` (EC2 in `us-east-1`) |
| Data/auth | **Convex** (managed), **Clerk** (managed), **Arcjet** (managed) | external SaaS — not Terraformed |
| DNS / edge | **Cloudflare** zone `harness.nz` | — |

Terraform owns: the EC2 host + its Elastic IP + security group + SSM instance
profile, the Cloudflare DNS records and Worker custom-domain bindings, and the
Atlantis server. It does **not** own the Worker scripts (wrangler/CI), Convex,
Clerk, or Arcjet.

> Today prod and staging share one EC2 host, so `environments/production` owns
> that host and `environments/staging` only manages staging DNS (pointing at the
> same IP, read from production's state). The forward path — a dedicated staging
> host — is a `module "compute"` block away (noted in `environments/staging/main.tf`).

## Layout

```
bootstrap/                 # S3 state bucket + DynamoDB lock table (run once, local state)
modules/
  network/                 # security group for the API host
  compute/                 # EC2 instance + Elastic IP + SSM instance profile
  dns/                     # Cloudflare records + Worker custom-domain bindings
  atlantis/                # Atlantis on ECS Fargate (ALB + EFS + Secrets Manager)
environments/
  production/              # prod API host + prod DNS                (state key: production/)
  staging/                 # staging DNS (shares prod host)          (state key: staging/)
  atlantis/                # the Atlantis server                     (state key: atlantis/)
atlantis.yaml              # repo-level Atlantis project config
.github/workflows/         # fmt + validate PR checks (complement Atlantis)
```

Each `environments/*` dir is an independent Terraform root with its own state
and is an Atlantis "project".

## First-time setup

1. **State backend** (once, local state):
   ```bash
   cd bootstrap && terraform init && terraform apply
   ```
   Creates `harness-infra-tfstate` (S3) and `harness-infra-tflock` (DynamoDB).

2. **Per environment**: copy the example vars and init against the S3 backend.
   ```bash
   cd environments/production
   cp terraform.tfvars.example terraform.tfvars   # fill in (gitignored)
   terraform init
   terraform plan
   ```
   Auth: AWS via the usual SDK chain (`AWS_PROFILE` / role); Cloudflare via
   `export CLOUDFLARE_API_TOKEN=...`.

3. **Adopt the existing resources** instead of recreating them — import each,
   then confirm `plan` shows no changes. Use the real IDs from your account /
   internal runbook (kept out of this public repo):
   ```bash
   cd environments/production
   terraform import 'module.compute.aws_instance.this'           <instance-id>
   terraform import 'module.compute.aws_eip.this'                <eipalloc-id>
   terraform import 'module.compute.aws_iam_role.this'           harness-api-role
   terraform import 'module.compute.aws_iam_instance_profile.this' harness-api-profile
   terraform import 'module.network.aws_security_group.this'     <sg-id>
   terraform import 'module.dns.cloudflare_record.a["backend.harness.nz"]'  <zone-id>/<record-id>
   terraform import 'module.dns.cloudflare_worker_domain.web["harness.nz"]' <account-id>/<domain-id>
   ```
   `module.compute` ignores changes to `ami`/`user_data`, so adopting the running
   box won't try to replace it. (Importing the security-group *rules* —
   `aws_vpc_security_group_ingress_rule.*` — is fiddly; it's usually fine to let
   Terraform recreate just the rules on the existing SG.)

## Atlantis (PR-driven plan/apply)

1. **Stand up the server** (once): create the GitHub bot token + webhook secret
   in Secrets Manager, then `cd environments/atlantis && terraform apply`. It
   runs Atlantis on ECS Fargate behind an HTTPS ALB.
2. **DNS + webhook**: point `atlantis.harness.nz` at the ALB (output
   `alb_dns_name`), then add a GitHub webhook on this repo →
   `https://atlantis.harness.nz/events` (content-type `application/json`, the
   webhook secret, events: pushes, pull requests, issue comments, PR reviews).
3. **Permissions**: attach the IAM policies Atlantis needs to plan/apply to its
   task role (output `task_role_arn` / `task_role_policy_arns`).

### Day-to-day flow

1. Open a PR. Atlantis **autoplans** every affected project and comments the plan.
2. Get the PR **approved**.
3. Comment `atlantis apply` (or `atlantis apply -p production`). Apply is gated
   on `approved` + `mergeable` (enforced both in `atlantis.yaml` and server-side).
4. Merge.

`.github/workflows/terraform.yml` additionally runs `terraform fmt`/`validate` on
every PR as a fast, credential-free sanity check.

## Conventions

- Remote state in S3 (`harness-infra-tfstate`), locked via DynamoDB, one key per env.
- `*.tfvars` are gitignored; commit only `*.tfvars.example`.
- Provider pins: AWS `~> 5.0`, Cloudflare `~> 4.40`. Terraform `>= 1.9` (CI/Atlantis use `1.9.8`).

## Operating notes

- **Apply order:** `bootstrap` → `production` → `staging`. Staging reads
  production's `api_public_ip` via `terraform_remote_state`, so production must
  have applied at least once first. After any production apply that changes the
  EIP, run `atlantis plan -p staging` (no `when_modified` trigger covers a
  cross-state output change).
- **Lock files:** on first `init` of each root, run
  `terraform providers lock -platform=linux_amd64 -platform=darwin_arm64` and
  commit the resulting `.terraform.lock.hcl` (linux_amd64 is what Atlantis/CI
  run on). These ARE committed (not gitignored).
- **Worker domains — single owner:** Terraform owns the
  `cloudflare_worker_domain` hostname→Worker binding here. The app repo's
  `wrangler` deploy must NOT also declare a `routes`/`custom_domain` for the same
  hostname, or the two will fight on every deploy. Pick one owner per hostname.
- **Origin lockdown:** the production origin SG only admits 80/443 from
  Cloudflare's IP ranges (`cloudflare_ip_ranges`), so `backend.harness.nz` can't
  be reached directly, bypassing the edge. Keep `backend` DNS `proxied = true`.
