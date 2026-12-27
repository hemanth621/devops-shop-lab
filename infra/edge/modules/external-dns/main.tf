variable "cluster" { type = string }
variable "host" { type = string }
variable "zone_id" { type = string }
locals { account = "external-dns" }
module "identity" {
  source  = "../pod-identity"
  cluster = var.cluster
  account = local.account
  policy = jsonencode({ Version = "2012-10-17", Statement = [
    { Effect = "Allow", Action = ["route53:ListHostedZones", "route53:ListHostedZonesByName"], Resource = "*" },
    { Effect = "Allow", Action = ["route53:ListResourceRecordSets", "route53:ListTagsForResource", "route53:ChangeResourceRecordSets"], Resource = format("arn:aws:route53:::hostedzone/%s", var.zone_id) }
  ] })
}
resource "helm_release" "controller" {
  name       = local.account
  chart      = local.account
  namespace  = "kube-system"
  repository = "https://kubernetes-sigs.github.io/external-dns/"
  version    = "1.19.0"
  atomic     = true
  timeout    = 600
  values = [yamlencode({
    serviceAccount = { create = true, name = local.account }
    provider       = { name = "aws" }
    sources        = ["ingress"]
    policy         = "upsert-only"
    registry       = "txt"
    txtOwnerId     = var.cluster
    domainFilters  = [var.host]
    extraArgs      = ["--aws-zone-type=public", format("--zone-id-filter=%s", var.zone_id), "--ingress-class=alb", format("--regex-domain-filter=^%s[.]?$", replace(var.host, ".", "[.]"))]
  })]
  depends_on = [module.identity]
}
