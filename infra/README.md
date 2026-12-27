# Shop infrastructure lab

This stack prepares AWS for the five shop services. Applying it incurs charges, including EKS, EC2, EBS, NAT, public IPv4 and logs. For a free-standing local exercise use compose.cart.yaml at the repository root instead.

## What students build

- Mumbai VPC across two availability zones. Private nodes use one shared NAT gateway to reduce lab costs. Loss of its zone affects internet egress in both zones.
- EKS with two on-demand t3.large workers, a private API endpoint and public API access from one operator IPv4 address. The Terraform creator receives cluster admin access. Use a dedicated lab role.
- CoreDNS, kube-proxy, VPC CNI, Pod Identity agent and EBS CSI. The driver can provision persistent storage for a future Redis PVC.
- Five ECR repositories. Tag images with a unique Git commit SHA. Push the Redis image only if you choose to mirror it separately.

## Prepare

Use Terraform 1.10 or newer, AWS CLI and kubectl. Work in a dedicated training account. Use one stack per account and region. Run from the repository root in Bash.

~~~bash
cd infra
aws sts get-caller-identity
cp terraform.tfvars.example terraform.tfvars
~~~

Edit terraform.tfvars with the intended account ID and your workstation's public IPv4 address followed by /32. Replace both example values. Check EKS version availability and EC2 quotas before applying.

For shared use, arrange a private versioned S3 bucket in Mumbai first. Copy backend.tf.example to backend.tf and run terraform init -backend-config="bucket=YOUR_BUCKET" instead of the first command below. Give the lab role access to the state and lock objects. Keep local state only on a persistent private machine. Never commit state, credentials or saved plans.

## Plan, review and provision

~~~bash
terraform init
terraform fmt -check
terraform validate
terraform plan -out=dev.tfplan
terraform show dev.tfplan
~~~

Confirm the account, costs and resources before running the next commands. Use the same AWS role for kubectl.

~~~bash
terraform apply dev.tfplan
aws eks update-kubeconfig --region ap-south-1 --name devops-shop-dev
kubectl get nodes
kubectl get pods -n kube-system
terraform output repositories
~~~

## Scope and cleanup

This stack stops at the cluster and registries. Redis, application workloads, ingress, DNS, TLS and CI/CD are separate lessons. No public storefront is deployed. The current source still depends on services outside this lab.

Remove any Kubernetes ingress, load balancer services and PVCs created in later labs first. Back up data you need. ECR repositories reject deletion while nonempty. Preserve wanted images and clear only the lab repositories before teardown. From the same infra directory and state, run terraform plan -destroy and review it, then terraform destroy. Check for remaining cloud resources and charges. The optional state bucket is managed separately.

## How the modules fit together

Start in [main.tf](main.tf). Run Terraform from infra, never separately inside the child modules. Each module has a variables.tf for inputs, main.tf for resources and outputs.tf for results.

| Module | What it owns | What uses it |
| --- | --- | --- |
| [network](modules/network) | VPC, subnets, routing and one NAT gateway | Cluster receives the VPC ID and private subnet IDs |
| [storage](modules/storage) | IAM role and policy for EBS CSI | Cluster passes the role to the EBS driver through Pod Identity |
| [cluster](modules/cluster) | EKS, worker nodes and add-ons | Kubernetes workloads use the nodes and storage driver |
| [registry](modules/registry) | One immutable ECR repository per application service | Image builds use the repository URLs |

For an existing deployment keep the same backend, state key and workspace. Run terraform init again after pulling the module changes. The moved.tf mappings preserve the original addresses through Terraform state migration. Review the plan for unexpected replacements before applying. Do not create a second state for this refactor.

## Application requirements

The following are proposed internal service names and ports based on the upstream demo. The current Compose lab covers only cart and Redis.

| Service | Port | Runtime dependencies |
| --- | --- | --- |
| frontend | 8080 HTTP | Cart, checkout, catalog, currency, shipping, ads, recommendations and image assets |
| product-catalog | 3550 gRPC | Bundled products/products.json |
| cart | 7070 gRPC | REDIS_ADDR=redis:6379 |
| checkout | 5050 gRPC | CART_ADDR, PRODUCT_CATALOG_ADDR, PAYMENT_ADDR, SHIPPING_ADDR, CURRENCY_ADDR and EMAIL_ADDR |
| payment | 50051 gRPC | Simulated payment processing |
| redis | 6379 TCP | Internal service. Use a StatefulSet with a PVC and an EBS-backed StorageClass for persistence on EKS. |

To run the full store, provide the missing services or simplify those calls first. Supply product images, configure or disable flagd and configure telemetry exporters. Leave KAFKA_ADDR unset to skip checkout event publishing. The five services do not require an RDS database. No separate Redis ECR repository is needed when using the official image.

For a first Kubernetes lab, deploy Redis and cart with internal Services, then verify a cart write and read. Add the remaining services after resolving their dependencies. Expose only the frontend through an ingress controller. The subnet tags prepare for an ALB but do not install its controller.

## Offline checks

After initialization, run terraform test. The tests mock AWS to check the five repository names and reject an unrestricted cluster API CIDR. They do not verify AWS capacity or IAM permissions.

## Optional DNS and HTTPS

After provisioning EKS, follow the [edge lab](edge/README.md) for Route 53, ACM DNS validation, ALB, ExternalDNS and Pod Identity. Use a separate state key. Destroy the edge stack before EKS.
