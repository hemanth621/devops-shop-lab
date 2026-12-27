variable "cluster" { type = string }
variable "account" { type = string }
variable "policy" { type = string }
resource "aws_iam_role" "controller" {
  name_prefix = "shop-controller-"
  assume_role_policy = jsonencode({ Version = "2012-10-17", Statement = [{
    Effect = "Allow", Principal = { Service = "pods.eks.amazonaws.com" }, Action = ["sts:AssumeRole", "sts:TagSession"], Condition = { StringEquals = {
      "aws:RequestTag/eks-cluster-name"           = var.cluster
      "aws:RequestTag/kubernetes-namespace"       = "kube-system"
      "aws:RequestTag/kubernetes-service-account" = var.account
    } }
  }] })
}
resource "aws_iam_role_policy" "permissions" {
  name   = var.account
  role   = aws_iam_role.controller.id
  policy = var.policy
}
resource "aws_eks_pod_identity_association" "controller" {
  cluster_name    = var.cluster
  namespace       = "kube-system"
  service_account = var.account
  role_arn        = aws_iam_role.controller.arn
  depends_on      = [aws_iam_role_policy.permissions]
}
