resource "aws_ecr_repository" "service" {
  for_each             = var.services
  name                 = format("%s/%s", var.name, each.key)
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false
  image_scanning_configuration { scan_on_push = true }
}
