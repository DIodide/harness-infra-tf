# The Atlantis server itself (ECS Fargate + HTTPS ALB).
#
# Bootstrapping order (chicken-and-egg): Atlantis manages all infra including
# itself. Apply this root once by hand (or from CI) to stand Atlantis up; from
# then on it can manage its own updates via the `atlantis` project in
# atlantis.yaml.

module "atlantis" {
  source = "../../modules/atlantis"

  name               = "harness-atlantis"
  region             = var.region
  vpc_id             = var.vpc_id
  public_subnet_ids  = var.public_subnet_ids
  service_subnet_ids = var.service_subnet_ids
  assign_public_ip   = true

  certificate_arn = var.certificate_arn
  atlantis_url    = var.atlantis_url
  repo_allowlist  = var.repo_allowlist

  github_user             = var.github_user
  github_token_secret_arn = var.github_token_secret_arn
  webhook_secret_arn      = var.webhook_secret_arn

  alb_ingress_cidrs     = var.alb_ingress_cidrs
  task_role_policy_arns = var.task_role_policy_arns
}
