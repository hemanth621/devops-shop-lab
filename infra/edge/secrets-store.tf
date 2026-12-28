# Install ASCP and its bundled CSI driver together to avoid duplicate ownership.
resource "helm_release" "secrets_store" {
  name       = "shop-secrets"
  namespace  = "kube-system"
  repository = "https://aws.github.io/secrets-store-csi-driver-provider-aws"
  chart      = "secrets-store-csi-driver-provider-aws"
  version    = "4.0.0"
  atomic     = true
  timeout    = 600

  values = [yamlencode({
    "secrets-store-csi-driver" = {
      install = true
      # Redis mounts the password and Cart reads the synced redis-auth Secret.
      syncSecret = { enabled = true }
      tokenRequests = [
        { audience = "sts.amazonaws.com" },
        { audience = "pods.eks.amazonaws.com" }
      ]
    }
  })]
}
