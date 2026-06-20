variable "region" {
  type    = string
  default = "us-east-1"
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
  description = "Cloudflare Worker serving the staging frontend."
  type        = string
  default     = "harness-web-staging"
}

variable "apex_hostname" {
  description = "Staging frontend hostname."
  type        = string
  default     = "staging.harness.nz"
}

variable "backend_hostname" {
  description = "Staging backend hostname (shares the prod host on port 8001)."
  type        = string
  default     = "backend-staging.harness.nz"
}
