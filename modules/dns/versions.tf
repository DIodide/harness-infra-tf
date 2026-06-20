terraform {
  required_version = ">= 1.9.0"

  # A child module must declare its own provider SOURCE — only provider
  # configuration is inherited from the root, not the source/version. Without
  # this, Terraform infers the non-existent hashicorp/cloudflare and init fails.
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.40"
    }
  }
}
