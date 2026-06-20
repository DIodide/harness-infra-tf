output "backend_origin_ip" {
  description = "API host IP staging DNS points at (sourced from production state)."
  value       = data.terraform_remote_state.production.outputs.api_public_ip
}
