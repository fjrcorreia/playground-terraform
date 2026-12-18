module "network" {
  source = "../../../modules/aws/networking"

  name = "playground"
  cidr = "10.20.0.0/16"
  # Physical IDs keep placement stable across accounts.
  zone_ids = ["use1-az1", "use1-az2"]

  public_worker_ips = true
}

output "network" {
  value = module.network.network
}
