variable "host" { type = string }
variable "zone_id" { type = string }
resource "aws_acm_certificate" "shop" {
  domain_name       = var.host
  validation_method = "DNS"
  lifecycle { create_before_destroy = true }
}
locals { proof = one(aws_acm_certificate.shop.domain_validation_options) }
resource "aws_route53_record" "proof" {
  zone_id         = var.zone_id
  name            = local.proof.resource_record_name
  type            = local.proof.resource_record_type
  records         = [local.proof.resource_record_value]
  ttl             = 60
  allow_overwrite = false
}
resource "aws_acm_certificate_validation" "shop" {
  certificate_arn         = aws_acm_certificate.shop.arn
  validation_record_fqdns = [aws_route53_record.proof.fqdn]
}
output "arn" { value = aws_acm_certificate_validation.shop.certificate_arn }
