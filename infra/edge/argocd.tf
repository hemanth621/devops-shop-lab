# Bootstrap Argo CD with Terraform. Argo CD owns the shop workloads.
locals {
  shop_repo = "https://github.com/hemanth621/devops-shop-lab.git"
  shop_destination = {
    server    = "https://kubernetes.default.svc"
    namespace = "shop"
  }
}

resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "10.20.14"
  atomic           = true
  timeout          = 900
  depends_on       = [helm_release.secrets_store, aws_eks_pod_identity_association.redis]

  values = [yamlencode({
    server        = { service = { type = "ClusterIP" } }
    dex           = { enabled = false }
    notifications = { enabled = false }
    extraObjects = [
      {
        apiVersion = "argoproj.io/v1alpha1"
        kind       = "AppProject"
        metadata   = { name = "shop", namespace = "argocd" }
        spec = {
          sourceRepos  = [local.shop_repo]
          destinations = [local.shop_destination]
          clusterResourceWhitelist = [
            { group = "storage.k8s.io", kind = "StorageClass" }
          ]
          namespaceResourceWhitelist = [
            { group = "", kind = "ConfigMap" },
            { group = "", kind = "Service" },
            { group = "", kind = "ServiceAccount" },
            { group = "apps", kind = "Deployment" },
            { group = "apps", kind = "StatefulSet" },
            { group = "secrets-store.csi.x-k8s.io", kind = "SecretProviderClass" }
          ]
        }
      },
      {
        apiVersion = "argoproj.io/v1alpha1"
        kind       = "Application"
        metadata   = { name = "shop", namespace = "argocd" }
        spec = {
          project     = "shop"
          destination = local.shop_destination
          source = {
            repoURL        = local.shop_repo
            targetRevision = "main"
            path           = "k8s"
          }
          syncPolicy = {
            automated   = { selfHeal = true, prune = false }
            syncOptions = ["CreateNamespace=true"]
            retry       = { limit = 5 }
          }
        }
      }
    ]
  })]
}
