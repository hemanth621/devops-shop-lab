terraform {
  backend "s3" {
    bucket       = "devops-shop-tfstate-125162420103-ap-south-1"
    key          = "dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
