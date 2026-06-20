provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "harness"
      Component = "atlantis"
      ManagedBy = "terraform"
    }
  }
}
