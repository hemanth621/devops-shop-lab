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
