moved {
  from = module.vpc
  to   = module.network.module.vpc
}

moved {
  from = module.eks
  to   = module.cluster.module.eks
}

moved {
  from = aws_ecr_repository.service
  to   = module.registry.aws_ecr_repository.service
}

moved {
  from = aws_iam_role.ebs
  to   = module.storage.aws_iam_role.ebs
}

moved {
  from = aws_iam_role_policy_attachment.ebs
  to   = module.storage.aws_iam_role_policy_attachment.ebs
}
