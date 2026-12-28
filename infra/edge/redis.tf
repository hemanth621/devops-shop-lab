terraform {
  required_version = ">= 1.11"
}

resource "aws_secretsmanager_secret" "redis" {
  name                    = "devops-shop/dev/redis-password"
  recovery_window_in_days = 7
}

ephemeral "aws_secretsmanager_random_password" "redis" {
  password_length     = 48
  exclude_punctuation = true
  include_space       = false
}

resource "aws_secretsmanager_secret_version" "redis" {
  secret_id        = aws_secretsmanager_secret.redis.id
  secret_string_wo = ephemeral.aws_secretsmanager_random_password.redis.random_password
  # Increment only for a coordinated Redis and Cart password rotation.
  secret_string_wo_version = 1
}

resource "aws_iam_role" "redis" {
  name_prefix = "shop-redis-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "pods.eks.amazonaws.com" }
      Action    = ["sts:AssumeRole", "sts:TagSession"]
      Condition = {
        StringEquals = {
          "aws:RequestTag/eks-cluster-name"           = var.cluster_name
          "aws:RequestTag/kubernetes-namespace"       = "shop"
          "aws:RequestTag/kubernetes-service-account" = "redis"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "redis" {
  name = "read-redis-password"
  role = aws_iam_role.redis.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
      Resource = aws_secretsmanager_secret.redis.arn
    }]
  })
}

resource "aws_eks_pod_identity_association" "redis" {
  cluster_name    = var.cluster_name
  namespace       = "shop"
  service_account = "redis"
  role_arn        = aws_iam_role.redis.arn
  depends_on      = [aws_iam_role_policy.redis, aws_secretsmanager_secret_version.redis]
}
