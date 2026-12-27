resource "aws_ecr_repository" "service" {
  for_each             = toset(["frontend", "cart", "checkout", "product-catalog", "payment"])
  name                 = format("%s/%s", local.name, each.key)
  image_tag_mutability = "IMMUTABLE"
  force_delete         = false
  image_scanning_configuration { scan_on_push = true }
}
output "repositories" { value = { for name, repo in aws_ecr_repository.service : name => repo.repository_url } }
