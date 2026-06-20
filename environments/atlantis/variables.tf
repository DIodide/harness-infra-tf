variable "region" {
  type    = string
  default = "us-east-1"
}

variable "vpc_id" {
  description = "VPC to deploy Atlantis into (e.g. the default VPC)."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnets for the ALB (>= 2 AZs)."
  type        = list(string)
}

variable "service_subnet_ids" {
  description = "Subnets for the Fargate task."
  type        = list(string)
}

variable "certificate_arn" {
  description = "ACM cert ARN for atlantis.harness.nz."
  type        = string
}

variable "github_user" {
  description = "GitHub user/bot Atlantis authenticates as."
  type        = string
}

variable "github_token_secret_arn" {
  description = "Secrets Manager ARN with the GitHub token."
  type        = string
}

variable "webhook_secret_arn" {
  description = "Secrets Manager ARN with the webhook secret."
  type        = string
}

variable "atlantis_url" {
  type    = string
  default = "https://atlantis.harness.nz"
}

variable "repo_allowlist" {
  type    = string
  default = "github.com/DIodide/harness-infra-tf"
}

variable "alb_ingress_cidrs" {
  description = "CIDRs allowed to reach the Atlantis ALB (GitHub webhook senders + operators). Fail closed by default — set in tfvars."
  type        = list(string)
  default     = []
}

variable "task_role_policy_arns" {
  description = "IAM policies granting Atlantis the permissions to plan/apply the managed infra."
  type        = list(string)
  default     = []
}
