mock_provider "aws" {}
variables {
  account_id = "123456789012"
  admin_cidr = "192.0.2.10/32"
}
override_module {
  target  = module.network
  outputs = { vpc_id = "vpc-abc", private_subnets = ["subnet-a", "subnet-b"] }
}
override_module {
  target  = module.storage
  outputs = { role_arn = "arn:aws:iam::123456789012:role/example" }
}
override_module {
  target  = module.cluster
  outputs = { cluster_name = "devops-shop-dev" }
}
run "service_repositories" {
  command = plan
  assert {
    condition     = toset(keys(output.repositories)) == toset(["cart", "checkout", "frontend", "payment", "product-catalog"])
    error_message = "Expected a repository for each of the five shop services."
  }
}
run "reject_open_api" {
  command = plan
  variables { admin_cidr = "0.0.0.0/0" }
  expect_failures = [var.admin_cidr]
}
