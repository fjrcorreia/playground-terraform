variable "flux_secret_id" {
  type        = string
  description = "Existing Secrets Manager secret name in the playground account."
  default     = "playground/flux/deploy-key"
}

# Metadata only. Never read SecretString into a Terraform data source.
data "aws_secretsmanager_secret" "flux" {
  name = var.flux_secret_id
}

locals {
  flux_dir = "${path.module}/flux"
}

resource "terraform_data" "flux" {
  depends_on = [module.kubernetes]

  triggers_replace = {
    endpoint = module.kubernetes.cluster_endpoint
    secret   = data.aws_secretsmanager_secret.flux.arn
    files    = { for f in fileset(local.flux_dir, "*") : f => filesha256("${local.flux_dir}/${f}") }
  }

  provisioner "local-exec" {
    working_dir = local.flux_dir
    command     = "bash install.sh"
    environment = {
      CLUSTER_NAME     = module.kubernetes.name
      CLUSTER_ENDPOINT = module.kubernetes.cluster_endpoint
      FLUX_SECRET_ARN  = data.aws_secretsmanager_secret.flux.arn
    }
  }
}
