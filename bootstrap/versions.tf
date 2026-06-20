terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Bootstrap uses LOCAL state (chicken-and-egg: it creates the S3 bucket that
  # every other root uses for remote state). Run it once, locally. After it
  # applies, you may optionally migrate this state into the bucket it created.
}

provider "aws" {
  region = var.region
}
