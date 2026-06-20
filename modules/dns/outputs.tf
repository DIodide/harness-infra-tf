output "a_record_hostnames" {
  description = "FQDNs of the managed A records."
  value       = [for r in cloudflare_record.a : r.hostname]
}

output "worker_domains" {
  description = "Hostnames bound to Workers."
  value       = [for d in cloudflare_worker_domain.web : d.hostname]
}
