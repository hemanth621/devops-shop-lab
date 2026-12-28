module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.0.0"

  name               = var.name
  kubernetes_version = var.kubernetes_version

  endpoint_private_access      = true
  endpoint_public_access       = true
  endpoint_public_access_cidrs = ["0.0.0.0/0"]

  enable_cluster_creator_admin_permissions = true

  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnets

  # EKS Access Entry
  access_entries = {
    venky = {
      principal_arn     = "arn:aws:iam::125162420103:user/venky"
      kubernetes_groups = ["shop-observers"]

      policy_associations = {
        view = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSViewPolicy"

          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  # EKS Add-ons
  addons = {
    coredns                = {}
    kube-proxy             = {}
    vpc-cni                = { before_compute = true }
    eks-pod-identity-agent = { before_compute = true }

    aws-ebs-csi-driver = {
      pod_identity_association = [
        {
          role_arn        = var.ebs_role_arn
          service_account = "ebs-csi-controller-sa"
        }
      ]
    }
  }

  # Managed Node Group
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
