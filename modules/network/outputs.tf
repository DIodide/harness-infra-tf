output "security_group_id" {
  description = "ID of the API host security group."
  value       = aws_security_group.this.id
}

output "vpc_id" {
  description = "VPC the security group lives in."
  value       = local.vpc_id
}
