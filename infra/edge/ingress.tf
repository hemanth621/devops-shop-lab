output "frontend_ingress" {
  description = "Apply only after the shop/frontend Service exists on port 8080."
  value = var.enable_https ? yamlencode({
    apiVersion = "networking.k8s.io/v1"
    kind       = "Ingress"
    metadata = {
      name      = "frontend"
      namespace = "shop"
      annotations = {
        "alb.ingress.kubernetes.io/scheme"          = "internet-facing"
        "alb.ingress.kubernetes.io/target-type"     = "ip"
        "alb.ingress.kubernetes.io/certificate-arn" = module.certificate[0].arn
        "alb.ingress.kubernetes.io/listen-ports"    = jsonencode([{ HTTP = 80 }, { HTTPS = 443 }])
        "alb.ingress.kubernetes.io/ssl-redirect"    = "443"
        "alb.ingress.kubernetes.io/success-codes"   = "200-399"
      }
    }
    spec = { ingressClassName = "alb", rules = [{ host = local.host, http = { paths = [{
      path = "/", pathType = "Prefix", backend = { service = { name = "frontend", port = { number = 8080 } } }
    }] } }] }
  }) : null
}
