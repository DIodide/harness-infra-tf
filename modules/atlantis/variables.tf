variable "name" {
  description = "Name prefix for Atlantis resources."
  type        = string
  default     = "harness-atlantis"
}

variable "region" {
  description = "AWS region (used for the CloudWatch Logs awslogs driver)."
  type        = string
}

variable "vpc_id" {
  description = "VPC to deploy Atlantis into."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnets for the ALB (>= 2 AZs)."
  type        = list(string)
}

variable "service_subnet_ids" {
  description = "Subnets for the Fargate task. Public subnets are fine with assign_public_ip=true; private subnets need a NAT gateway."
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Give the Fargate task a public IP (needed if service_subnet_ids are public, no NAT)."
  type        = bool
  default     = true
}

variable "certificate_arn" {
  description = "ACM certificate ARN for the Atlantis HTTPS listener (e.g. atlantis.harness.nz)."
  type        = string
}

variable "atlantis_url" {
  description = "Public URL Atlantis is reachable at (the GitHub webhook target)."
  type        = string
  default     = "https://atlantis.harness.nz"
}

variable "atlantis_image" {
  description = "Atlantis container image (pin a version)."
  type        = string
  default     = "ghcr.io/runatlantis/atlantis:v0.28.5"
}

variable "repo_allowlist" {
  description = "ATLANTIS_REPO_ALLOWLIST value."
  type        = string
  default     = "github.com/DIodide/harness-infra-tf"
}

variable "github_user" {
  description = "GitHub user/bot Atlantis authenticates as."
  type        = string
}

variable "github_token_secret_arn" {
  description = "Secrets Manager ARN holding the GitHub token (ATLANTIS_GH_TOKEN). Created out-of-band; never store the value in Terraform."
  type        = string
}

variable "webhook_secret_arn" {
  description = "Secrets Manager ARN holding the webhook secret (ATLANTIS_GH_WEBHOOK_SECRET)."
  type        = string
}

variable "alb_ingress_cidrs" {
  description = "CIDRs allowed to reach the Atlantis ALB (GitHub webhook senders + operators). Fail closed by default — set to GitHub hook ranges + admin IPs."
  type        = list(string)
  default     = []
}

variable "task_role_policy_arns" {
  description = <<-EOT
    IAM policy ARNs attached to the Atlantis TASK role — i.e. the permissions
    Atlantis uses to run `terraform plan/apply` against your infra. Scope these
    to exactly what the managed resources need. Empty by default so nothing is
    over-granted accidentally.
  EOT
  type        = list(string)
  default     = []
}

variable "cpu" {
  description = "Fargate task CPU units."
  type        = number
  default     = 512
}

variable "memory" {
  description = "Fargate task memory (MiB)."
  type        = number
  default     = 1024
}

variable "log_retention_days" {
  description = "CloudWatch log retention."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Extra tags."
  type        = map(string)
  default     = {}
}
