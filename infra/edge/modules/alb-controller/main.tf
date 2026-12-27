variable "cluster" { type = string }
variable "region" { type = string }
variable "vpc_id" { type = string }
locals { account = "aws-load-balancer-controller" }
module "identity" {
  source  = "../pod-identity"
  cluster = var.cluster
  account = local.account
  policy  = file(format("%s/iam_policy.json", path.module))
}
resource "helm_release" "controller" {
  name       = local.account
  chart      = local.account
  namespace  = "kube-system"
  repository = "https://aws.github.io/eks-charts"
  version    = "1.14.0"
  atomic     = true
  timeout    = 600
  values = [yamlencode({
    serviceAccount = { create = true, name = local.account }
    clusterName    = var.cluster
    region         = var.region
    vpcId          = var.vpc_id
  })]
  depends_on = [module.identity]
}
