variable "zone_id" {
  description = "Cloudflare zone ID for harness.nz."
  type        = string
}

variable "account_id" {
  description = "Cloudflare account ID (required to bind Worker custom domains)."
  type        = string
}

variable "a_records" {
  description = <<-EOT
    A records to manage, e.g. the backend origin hostnames pointing at the API
    host's Elastic IP. `proxied = true` puts the record behind Cloudflare.
  EOT
  type = list(object({
    name    = string # e.g. "backend" -> backend.harness.nz, or "@" for apex
    value   = string # IPv4
    proxied = optional(bool, true)
    ttl     = optional(number, 1) # 1 = automatic (required when proxied)
  }))
  default = []
}

variable "worker_domains" {
  description = <<-EOT
    Worker custom domains: bind a hostname to a Cloudflare Worker. The Worker
    SCRIPT itself is deployed by the application repo's wrangler CI — Terraform
    only owns the hostname->worker binding.
  EOT
  type = list(object({
    hostname = string # full hostname, e.g. "harness.nz" or "staging.harness.nz"
    service  = string # Worker name, e.g. "harness-web"
  }))
  default = []
}
