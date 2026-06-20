variable "region" {
  type    = string
  default = "us-east-1"
}

variable "ami" {
  description = "AMI for the API host (Amazon Linux 2023). See README import note — the live host already exists."
  type        = string
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

variable "key_name" {
  description = "EC2 key pair name (the backend CD pipeline rsyncs over this key)."
  type        = string
}

variable "ssh_ingress_cidrs" {
  description = "Admin CIDRs allowed to SSH to the API host."
  type        = list(string)
  default     = []
}

variable "cloudflare_zone_id" {
  description = "Cloudflare zone ID for harness.nz."
  type        = string
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID."
  type        = string
}

variable "web_worker_name" {
  description = "Cloudflare Worker serving the production frontend."
  type        = string
  default     = "harness-web"
}

variable "apex_hostname" {
  description = "Production frontend hostname (apex)."
  type        = string
  default     = "harness.nz"
}

variable "backend_hostname" {
  description = "Production backend hostname."
  type        = string
  default     = "backend.harness.nz"
}
