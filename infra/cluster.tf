module "eks" {
  source                                   = "terraform-aws-modules/eks/aws"
  version                                  = "21.0.0"
  name                                     = local.name
  kubernetes_version                       = var.kubernetes_version
  endpoint_private_access                  = true
  endpoint_public_access                   = true
  endpoint_public_access_cidrs             = [var.admin_cidr]
  enable_cluster_creator_admin_permissions = true
  vpc_id                                   = module.vpc.vpc_id
  subnet_ids                               = module.vpc.private_subnets
  addons = {
    coredns                = {}
    kube-proxy             = {}
    vpc-cni                = { before_compute = true }
    eks-pod-identity-agent = { before_compute = true }
    aws-ebs-csi-driver = {
      pod_identity_association = [{ role_arn = aws_iam_role.ebs.arn, service_account = "ebs-csi-controller-sa" }]
    }
  }
  eks_managed_node_groups = {
    general = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = ["t3.large"]
      min_size       = 1
      desired_size   = 2
      max_size       = 3
      capacity_type  = "ON_DEMAND"
    }
  }
  depends_on = [module.vpc, aws_iam_role_policy_attachment.ebs]
}
output "cluster_name" { value = module.eks.cluster_name }
output "vpc_id" { value = module.vpc.vpc_id }
