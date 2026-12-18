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
