provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project     = "harness"
      Environment = "production"
      ManagedBy   = "terraform"
    }
  }
}

# Reads the API token from the CLOUDFLARE_API_TOKEN environment variable.
provider "cloudflare" {}
