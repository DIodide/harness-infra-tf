terraform {
  backend "s3" {
    bucket         = "harness-infra-tfstate"
    key            = "atlantis/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "harness-infra-tflock"
    encrypt        = true
  }
}
