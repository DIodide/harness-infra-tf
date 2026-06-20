output "alb_dns_name" {
  description = "Point atlantis.harness.nz at this, then set the GitHub webhook to <atlantis_url>/events."
  value       = module.atlantis.alb_dns_name
}

output "task_role_arn" {
  description = "Attach the plan/apply permissions Atlantis needs to this role."
  value       = module.atlantis.task_role_arn
}
