terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Remote state in the bucket created by bootstrap/.
  # The bucket name is passed at init time:
  #   terraform init -backend-config="bucket=<state_bucket output>"
  backend "s3" {
    key          = "infra/terraform.tfstate"
    region       = "ap-southeast-2"
    encrypt      = true
    use_lockfile = true # S3-native state locking (Terraform 1.10+), no DynamoDB table needed
  }
}

provider "aws" {
  region = var.region

  # Every resource gets these tags automatically. The OPA policy in
  # policies/ checks they are present on every plan.
  default_tags {
    tags = {
      Project     = "aws-iac-lab"
      Environment = "sandbox"
      Owner       = var.owner
      CostCentre  = "learning"
      ManagedBy   = "terraform"
    }
  }
}
