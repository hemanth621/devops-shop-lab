variable "domain" { type = string }
variable "create" { type = bool }
resource "aws_route53_zone" "new" {
  count         = var.create ? 1 : 0
  name          = var.domain
  force_destroy = false
}
data "aws_route53_zone" "existing" {
  count        = var.create ? 0 : 1
  name         = var.domain
  private_zone = false
}
output "id" { value = var.create ? aws_route53_zone.new[0].zone_id : data.aws_route53_zone.existing[0].zone_id }
output "servers" { value = var.create ? aws_route53_zone.new[0].name_servers : data.aws_route53_zone.existing[0].name_servers }
