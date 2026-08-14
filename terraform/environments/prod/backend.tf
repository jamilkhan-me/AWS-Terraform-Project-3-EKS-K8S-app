terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    # Reuse the same state bucket/table from your other Terraform projects
    # if you like - just make sure the "key" below is unique.
    bucket         = "REPLACE_WITH_YOUR_STATE_BUCKET"
    key            = "eks-k8s-app/prod/terraform.tfstate"
    region         = "eu-north-1"
    dynamodb_table = "REPLACE_WITH_YOUR_LOCK_TABLE"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region
}
