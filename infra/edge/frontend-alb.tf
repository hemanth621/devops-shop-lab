provider "kubernetes" {
  host                   = data.aws_eks_cluster.lab.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.lab.certificate_authority[0].data)
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.region]
  }
}

variable "publish_frontend" {
  type        = bool
  default     = false
  description = "Publish shop/frontend through a billable internet-facing ALB after deploying the app."
}

locals {
  publish_alb = var.publish_frontend && var.enable_https
}

data "kubernetes_service_v1" "frontend" {
  count = local.publish_alb ? 1 : 0
  metadata {
    name      = "frontend"
    namespace = "shop"
  }
}

resource "kubernetes_ingress_v1" "frontend" {
  count                  = local.publish_alb ? 1 : 0
  wait_for_load_balancer = true
  depends_on             = [module.alb, module.dns]

  metadata {
    name        = "frontend"
    namespace   = "shop"
    annotations = local.frontend_manifest.metadata.annotations
  }

  spec {
    ingress_class_name = "alb"
    rule {
      host = local.host
      http {
        path {
          path      = "/"
          path_type = "Prefix"
          backend {
            service {
              name = "frontend"
              port { number = 8080 }
            }
          }
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = try(contains([for p in data.kubernetes_service_v1.frontend[0].spec[0].port : p.port], 8080), false)
      error_message = "Deploy the shop/frontend Service on port 8080 before enabling publish_frontend."
    }
  }

  timeouts {
    create = "15m"
    delete = "15m"
  }
}

output "alb_dns_name" {
  value = try(kubernetes_ingress_v1.frontend[0].status[0].load_balancer[0].ingress[0].hostname, null)
}

