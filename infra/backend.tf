terraform {
  backend "s3" {
    key          = "devops-shop-lab/dev/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
