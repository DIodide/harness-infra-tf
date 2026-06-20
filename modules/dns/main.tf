# Cloudflare DNS + Worker custom-domain bindings for the harness.nz zone.
#
# Frontend (harness.nz, staging.harness.nz) is served by Cloudflare Workers
# (`harness-web` / `harness-web-staging`), deployed via wrangler in the app
# repo's CI. The Worker custom-domain binding creates/manages the proxied DNS
# record for that hostname automatically, so we do NOT also declare a
# cloudflare_record for Worker hostnames.
#
# Backend (backend.harness.nz, backend-staging.harness.nz) is a plain A record
# to the API host's Elastic IP.

resource "cloudflare_record" "a" {
  for_each = { for r in var.a_records : r.name => r }

  zone_id = var.zone_id
  name    = each.value.name
  type    = "A"
  content = each.value.value
  proxied = each.value.proxied
  ttl     = each.value.ttl
  comment = "Managed by terraform (harness-infra-tf)"
}

resource "cloudflare_worker_domain" "web" {
  for_each = { for d in var.worker_domains : d.hostname => d }

  account_id = var.account_id
  zone_id    = var.zone_id
  hostname   = each.value.hostname
  service    = each.value.service
}
