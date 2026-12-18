terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.75.0"
    }
  }
}

provider "aws" {
  region              = "us-east-1"
  allowed_account_ids = ["424440124781"]

  default_tags {
    tags = {
      Project     = "playground-terraform"
      Environment = "playground"
      ManagedBy   = "terraform"
    }
  }
}
