locals {
  frontend_manifest = var.enable_https ? {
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
  } : null
}

output "frontend_ingress" {
  description = "Preview only. Do not apply separately when publish_frontend is true."
  value       = var.enable_https ? yamlencode(local.frontend_manifest) : null
}

