output "alb_dns_name" {
  description = "ALB DNS name — point atlantis.harness.nz (CNAME) at this, then set the GitHub webhook to https://<atlantis_url>/events."
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "ALB hosted zone ID (for an alias/CNAME record)."
  value       = aws_lb.this.zone_id
}

output "cluster_name" {
  description = "ECS cluster name."
  value       = aws_ecs_cluster.this.name
}

output "service_name" {
  description = "ECS service name."
  value       = aws_ecs_service.this.name
}

output "task_role_arn" {
  description = "IAM role Atlantis runs terraform as — attach the needed plan/apply permissions here."
  value       = aws_iam_role.task.arn
}
