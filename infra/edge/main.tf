module "zone" {
  source = "./modules/route53"
  domain = var.domain
  create = var.create_zone
}
module "certificate" {
  source  = "./modules/acm"
  count   = var.enable_https ? 1 : 0
  host    = local.host
  zone_id = module.zone.id
}
module "alb" {
  source  = "./modules/alb-controller"
  count   = var.enable_https ? 1 : 0
  cluster = var.cluster_name
  region  = var.region
  vpc_id  = data.aws_eks_cluster.lab.vpc_config[0].vpc_id
}
module "dns" {
  source     = "./modules/external-dns"
  count      = var.enable_https ? 1 : 0
  cluster    = var.cluster_name
  host       = local.host
  zone_id    = module.zone.id
  depends_on = [module.alb]
}
