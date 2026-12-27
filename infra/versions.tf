terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.28"
    }
  }
}
provider "aws" {
  region              = var.region
  allowed_account_ids = [var.account_id]
  default_tags {
    tags = { Project = "devops-shop-lab", Environment = "dev", ManagedBy = "Terraform" }
  }
}
variable "region" { default = "ap-south-1" }
variable "account_id" {
  type        = string
  description = "Expected AWS account ID"
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Use a 12-digit AWS account ID."
  }
}
variable "admin_cidr" {
  type        = string
  description = "Public IPv4 of the workstation running kubectl, with /32"
  validation {
    condition     = can(cidrnetmask(var.admin_cidr)) && endswith(var.admin_cidr, "/32")
    error_message = "Enter one IPv4 address with /32."
  }
}
variable "kubernetes_version" { default = "1.35" }
locals { name = "devops-shop-dev" }
