output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "identity" {
  value = data.aws_caller_identity.current.arn
}

output "region" {
  value = data.aws_region.current.region
}

output "availability_zones" {
  value = data.aws_availability_zones.available.names
}
