variable "operator_ipv4" {
  type        = string
  description = "Public IPv4 of the workstation or VPN egress, without a prefix."

  validation {
    condition     = can(cidrnetmask("${var.operator_ipv4}/32")) && var.operator_ipv4 != "0.0.0.0"
    error_message = "Supply a single IPv4 address without a CIDR suffix."
  }
}

module "kubernetes" {
  source = "../../../modules/aws/kubernetes"

  name               = "playground"
  control_subnet_ids = module.network.network.private_subnet_ids
  worker_subnet_ids  = module.network.network.public_subnet_ids
  operator_ipv4      = var.operator_ipv4

  # Keep the internet route and associations until the worker has terminated.
  depends_on = [module.network]
}

output "cluster_name" {
  value = module.kubernetes.name
}
