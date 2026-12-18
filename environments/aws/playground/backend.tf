terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  backend "s3" {
    bucket              = "playground-terraform-state-424440124781"
    key                 = "environments/playground/terraform.tfstate"
    region              = "us-east-1"
    allowed_account_ids = ["424440124781"]
    encrypt             = true
    use_lockfile        = true
  }
}
