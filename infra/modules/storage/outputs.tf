output "role_arn" {
  value      = aws_iam_role.ebs.arn
  depends_on = [aws_iam_role_policy_attachment.ebs]
}
