# Staging environment.
#
# Staging currently runs on the SAME EC2 host as production (uvicorn :8001),
# so there is no compute/network here — only staging DNS. The backend origin IP
# is read from production's state so the two never drift.
#
# Forward path to a dedicated staging host: add `module "network"` + `module
# "compute"` here (as in production) and point the A record at its own EIP.

data "terraform_remote_state" "production" {
  backend = "s3"
  config = {
    bucket = "harness-infra-tfstate"
    key    = "production/terraform.tfstate"
    region = var.region
  }
}

module "dns" {
  source = "../../modules/dns"

  zone_id    = var.cloudflare_zone_id
  account_id = var.cloudflare_account_id

  a_records = [
    {
      name    = var.backend_hostname
      value   = data.terraform_remote_state.production.outputs.api_public_ip
      proxied = true
    },
  ]

  worker_domains = [
    {
      hostname = var.apex_hostname
      service  = var.web_worker_name
    },
  ]
}
