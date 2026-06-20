output "api_instance_id" {
  description = "EC2 instance ID of the API host."
  value       = module.compute.instance_id
}

output "api_public_ip" {
  description = "Elastic IP of the API host (staging reuses this for its DNS)."
  value       = module.compute.public_ip
}

output "security_group_id" {
  value = module.network.security_group_id
}
