mock_provider "aws" {
  mock_data "aws_eks_cluster" {
    defaults = { endpoint = "https://example.com", certificate_authority = [{ data = "dGVzdA==" }], vpc_config = [{ vpc_id = "vpc-0123456789abcdef0" }] }
  }
}
mock_provider "helm" {}
variables {
  account_id = "123456789012"
  domain     = "example.com"
}
run "reuse_zone" {
  command = plan
  assert {
    condition     = output.hostname == "shop.example.com" && length(module.certificate) == 0 && length(module.alb) == 0 && length(module.dns) == 0
    error_message = "The first stage must leave HTTPS and controllers off."
  }
}
run "new_zone_and_https" {
  command = plan
  variables {
    create_zone  = true
    enable_https = true
  }
  assert {
    condition     = length(module.certificate) == 1 && length(module.alb) == 1 && length(module.dns) == 1
    error_message = "Expected both controllers and certificate."
  }
}
run "reject_url" {
  command = plan
  variables { domain = "https://example.com" }
  expect_failures = [var.domain]
}
