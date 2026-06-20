variable "name" {
  description = "Name prefix for the security group."
  type        = string
}

variable "vpc_id" {
  description = "VPC the security group lives in. Empty string = account default VPC."
  type        = string
  default     = ""
}

variable "ssh_ingress_cidrs" {
  description = "CIDRs allowed to SSH (port 22). Lock this to admin IPs."
  type        = list(string)
  default     = []
}

variable "web_ingress_cidrs" {
  description = <<-EOT
    CIDRs allowed to reach HTTP/HTTPS (80/443) on the origin. Defaults to NONE
    (fail closed). For a Cloudflare-proxied backend, pass the Cloudflare IP
    ranges (the `cloudflare_ip_ranges` data source) so the origin only accepts
    proxied traffic and can't be hit directly.
  EOT
  type        = list(string)
  default     = []
}

variable "api_port_ingress_cidrs" {
  description = <<-EOT
    CIDRs allowed to reach uvicorn directly (8000 prod, 8001 staging). Prefer
    keeping these private (behind a reverse proxy on 443) and leaving this empty.
  EOT
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Extra tags."
  type        = map(string)
  default     = {}
}
