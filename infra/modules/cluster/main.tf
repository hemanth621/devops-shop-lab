module "eks" {
  source                                   = "terraform-aws-modules/eks/aws"
  version                                  = "21.0.0"
  name                                     = var.name
  kubernetes_version                       = var.kubernetes_version
  endpoint_private_access                  = true
  endpoint_public_access                   = true
  endpoint_public_access_cidrs             = [var.admin_cidr]
  enable_cluster_creator_admin_permissions = true
  vpc_id                                   = var.vpc_id
  subnet_ids                               = var.private_subnets
  addons = {
    coredns                = {}
    kube-proxy             = {}
    vpc-cni                = { before_compute = true }
    eks-pod-identity-agent = { before_compute = true }
    aws-ebs-csi-driver = {
      pod_identity_association = [{ role_arn = var.ebs_role_arn, service_account = "ebs-csi-controller-sa" }]
    }
  }
  eks_managed_node_groups = {
    general = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = ["m7i-flex.large"]
      min_size       = 1
      desired_size   = 2
      max_size       = 3
      capacity_type  = "ON_DEMAND"
    }
  }
}
