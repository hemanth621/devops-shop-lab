# DevOps Shop | EKS deployment
Plain Kubernetes YAML for devops-shop-dev in ap-south-1. Run these commands from the repository root in Git Bash or a Linux runner with access to the EKS endpoint. No Helm command or local Kubernetes cluster is needed. Do not recursively apply the templates. Run the render script before applying the application YAML. Do not use kubectl apply -f k8s/ directly.

## 1. Verify the target and images
The cluster must exist. Configure AWS CLI, kubectl, the EBS CSI driver, EKS Pod Identity Agent, Secrets Store CSI driver with Kubernetes Secret sync and its RBAC enabled, and the AWS Secrets Manager provider (ASCP). Check these separately. The EBS driver and Pod Identity Agent alone are insufficient.

```bash
export AWS_REGION=ap-south-1
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
aws eks update-kubeconfig --name devops-shop-dev --region "$AWS_REGION"
kubectl config current-context
kubectl get nodes
kubectl get csidriver
kubectl get crd secretproviderclasses.secrets-store.csi.x-k8s.io
kubectl -n kube-system get ds
```

Verify the account and cluster before proceeding. Use a tag already pushed to all eight repositories. Nodes need ECR pull access and connectivity to pull redis:7-alpine from Docker Hub. To mirror Redis change the image in redis.yaml. The following check stops on a missing image.

```bash
TAG=a944d02efe4ad58e41aae59dd9a1a578e1c1ad63
(
  set -e
  for app in cart checkout currency frontend payment product-catalog quote shipping; do
    aws ecr describe-images --repository-name "devops-shop-dev/$app" --image-ids "imageTag=$TAG" --query 'imageDetails[0].imageDigest' --output text
  done
  bash k8s/render.sh "$ACCOUNT" "$TAG" > shop-apps.yaml
)
```

## 2. Prepare Redis access
Use a dedicated Secrets Manager secret named devops-shop/dev/redis-password in Mumbai. Store a single raw randomly generated alphanumeric password of at least 32 characters, without quotes, JSON or a newline. Do not reuse a connection string from an earlier lab. The following creates a NEW secret only if needed. Secret storage and EBS incur charges.

```bash
set -o pipefail
openssl rand -hex 32 | tr -d '\n' | aws secretsmanager create-secret --name devops-shop/dev/redis-password --secret-string file:///dev/stdin --query ARN --output text
```

If your CLI cannot read stdin, use the Secrets Manager console to set the raw text. Keep values out of Git and logs. Use a dedicated role trusted by pods.eks.amazonaws.com for sts:AssumeRole and sts:TagSession, restricted to this cluster, namespace and service account. Grant secretsmanager:GetSecretValue and secretsmanager:DescribeSecret on just the secret ARN, plus kms:Decrypt if using a customer-managed key. Set REDIS_ROLE_ARN to the actual role ARN. Check existing associations before creating one.

```bash
kubectl apply -f k8s/namespace.yaml
kubectl apply --dry-run=server -f k8s/storage.yaml -f k8s/identity.yaml
kubectl apply -f k8s/storage.yaml -f k8s/identity.yaml
aws eks list-pod-identity-associations --cluster-name devops-shop-dev --namespace shop --service-account redis
# Only if the association is absent
aws eks create-pod-identity-association --cluster-name devops-shop-dev --namespace shop --service-account redis --role-arn "${REDIS_ROLE_ARN:?Set REDIS_ROLE_ARN}"
```

Redis mounts the password via CSI. The driver syncs redis-auth so Cart can build REDIS_ADDR. Restrict namespace Secret access. The app uses plaintext Redis traffic inside the cluster and logs the connection string at debug level. Keep debugging disabled. Coordinate password rotation with restarting Redis then Cart. This is a single-replica lab setup.

## 3. Apply privately and test
```bash
kubectl apply --dry-run=server -f shop-apps.yaml && kubectl apply -f shop-apps.yaml
kubectl -n shop rollout status statefulset/redis --timeout=5m
kubectl -n shop wait --for=condition=Available deployment --all --timeout=5m
kubectl -n shop get pods,svc,pvc
kubectl -n shop port-forward svc/frontend 18080:8080
```

Cart may briefly wait for the mounted Secret. For failures use kubectl -n shop get events --sort-by=.metadata.creationTimestamp. Check ECR tags for ImagePullBackOff and CSI or Pod Identity for FailedMount. From a second terminal run

```bash
curl -fsS http://localhost:18080/api/currency
curl -fsS 'http://localhost:18080/api/products?currencyCode=USD'
curl -fsSG http://localhost:18080/api/shipping --data-urlencode 'itemList=[{"productId":"OLJCESPC7Z","quantity":1}]' --data-urlencode 'address={}' --data-urlencode currencyCode=USD
```

Check cart and product images in the browser. Redeploy affected pods after changing ConfigMaps. The frontend retains the tested browser trace URL on localhost:4318. No collector, ads, email or recommendation service is included. Export warnings and missing optional features are possible. Use only synthetic test data.

## 4. Publish through Terraform
Keep the Ingress separate. After private tests, check whether Terraform already manages shop/frontend. If so, use that configuration. Otherwise review the frontend_ingress output from infra/edge before applying it separately. An Ingress may create a billable public ALB and change DNS through ExternalDNS. Resolve old Route 53 aliases for hemant-h.shop before publishing. Retained EBS storage incurs charges.
