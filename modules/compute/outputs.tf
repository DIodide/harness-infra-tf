output "instance_id" {
  description = "EC2 instance ID."
  value       = aws_instance.this.id
}

output "public_ip" {
  description = "Static Elastic IP of the API host."
  value       = aws_eip.this.public_ip
}

output "private_ip" {
  description = "Private IP of the API host."
  value       = aws_instance.this.private_ip
}

output "iam_role_name" {
  description = "Instance IAM role name."
  value       = aws_iam_role.this.name
}
