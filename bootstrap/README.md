# bootstrap

Creates the **Terraform remote-state backend**: a versioned, encrypted S3 bucket
and a DynamoDB lock table that every `environments/*` root uses.

This is the one root that uses **local state** (it has to — it creates the bucket
the others depend on). Run it once, by hand, before anything else:

```bash
cd bootstrap
terraform init
terraform apply
```

Then configure each environment's `backend.tf` to point at the outputs
(`state_bucket`, `lock_table`). The defaults already line up:

- bucket: `harness-infra-tfstate`
- table:  `harness-infra-tflock`

S3 bucket names are globally unique — if `harness-infra-tfstate` is taken, set
`-var state_bucket_name=...` and update the `environments/*/backend.tf` files to
match.
