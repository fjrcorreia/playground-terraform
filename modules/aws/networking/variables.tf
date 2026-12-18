terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

variable "name" {
  type = string
}

variable "cidr" {
  type        = string
  description = "IPv4 /16 for the VPC."

  validation {
    condition     = can(cidrnetmask(var.cidr)) && endswith(var.cidr, "/16")
    error_message = "Supply an IPv4 /16 network."
  }
}

variable "zone_ids" {
  type        = list(string)
  description = "Two distinct physical AZ IDs. Keep their order stable."

  validation {
    condition     = length(var.zone_ids) == 2 && length(distinct(var.zone_ids)) == 2
    error_message = "Choose two distinct availability zones."
  }
}

variable "public_worker_ips" {
  type        = bool
  default     = false
  description = "Assign IPv4 addresses to instances launched in public subnets."
}
