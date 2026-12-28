module "network" {
  source = "./modules/network"
  name   = local.name
}

module "registry" {
  source = "./modules/registry"
  name   = local.name

  services = toset([
    "frontend",
    "cart",
    "checkout",
    "product-catalog",
    "payment",
    "currency",
    "shipping",
    "quote"
  ])
}

module "storage" {
  source       = "./modules/storage"
  cluster_name = local.name
}

module "cluster" {
  source             = "./modules/cluster"
  name               = local.name
  kubernetes_version = var.kubernetes_version
  admin_cidr         = var.admin_cidr
  vpc_id             = module.network.vpc_id
  private_subnets    = module.network.private_subnets
  ebs_role_arn       = module.storage.role_arn
}
