terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    kubernetes = { source = "hashicorp/kubernetes", version = "~> 2.38.0" }
    aws        = { source = "hashicorp/aws", version = "~> 6.28" }
    helm       = { source = "hashicorp/helm", version = "~> 3.1" }
  }
}
provider "aws" {
  region              = var.region
  allowed_account_ids = [var.account_id]
}
data "aws_eks_cluster" "lab" { name = var.cluster_name }
provider "helm" {
  kubernetes = {
    host                   = data.aws_eks_cluster.lab.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.lab.certificate_authority[0].data)
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.region]
    }
  }
}

