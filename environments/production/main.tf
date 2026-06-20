# Production environment.
#
# Today production and staging share ONE EC2 host (uvicorn :8000 = prod,
# :8001 = staging). Production owns that host + its Elastic IP here; staging
# only manages its own DNS (pointing at this host's IP). See the README for the
# forward path to a dedicated staging host.

# backend.harness.nz is proxied through Cloudflare, so the origin should only
# accept 80/443 from Cloudflare's published IP ranges — never the open internet
# (that would let callers bypass the Cloudflare/Arcjet edge).
data "cloudflare_ip_ranges" "cloudflare" {}

module "network" {
  source = "../../modules/network"

  name              = "harness-api"
  ssh_ingress_cidrs = var.ssh_ingress_cidrs
  web_ingress_cidrs = data.cloudflare_ip_ranges.cloudflare.ipv4_cidr_blocks
  tags              = { Environment = "production" }
}

module "compute" {
  source = "../../modules/compute"

  name               = "harness-api"
  ami                = var.ami
  instance_type      = var.instance_type
  key_name           = var.key_name
  security_group_ids = [module.network.security_group_id]
  tags               = { Environment = "production" }
}

module "dns" {
  source = "../../modules/dns"

  zone_id    = var.cloudflare_zone_id
  account_id = var.cloudflare_account_id

  a_records = [
    {
      name    = var.backend_hostname
      value   = module.compute.public_ip
      proxied = true # origin must terminate 443 (reverse proxy) when proxied
    },
  ]

  worker_domains = [
    {
      hostname = var.apex_hostname
      service  = var.web_worker_name
    },
  ]
}
