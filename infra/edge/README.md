# DNS and HTTPS for the shop

This optional Terraform root uses its own state. Apply the parent infra project first. Keep its EKS Pod Identity agent running. Use an AWS CLI profile with EKS admin access and IAM permissions including PassRole. Run from the allowed workstation IP. Route 53 zones, load balancers and traffic can incur charges.

## 1. Select the public zone

From infra/edge copy terraform.tfvars.example to terraform.tfvars. Enter the same AWS account ID and region as the cluster. The storefront uses the zone apex (hemant-h.shop by default). Students must set domain to a public zone they control. Check existing apex A and AAAA records before publishing to avoid redirecting another site. Leave create_zone false to look up a single existing public zone in this account. Use true only to create a new zone. Keep this setting unchanged after creation.

Use the [S3 bootstrap guide](../bootstrap/README.md) and export the same TF_STATE_BUCKET as the parent stack. This root uses its own edge.tfstate key.

~~~bash
terraform init -backend-config="bucket=${TF_STATE_BUCKET:?Set TF_STATE_BUCKET}"
terraform validate
terraform test
terraform plan -out=zone.tfplan
~~~

Review the plan. With enable_https false, the stack only reads the cluster and looks up or creates the zone. Run terraform apply zone.tfplan and terraform output name_servers. For a fresh zone delegate its nameservers at the registrar or parent zone. Verify public delegation before proceeding. Do not change nameservers on an active domain until its existing records are accounted for.

## 2. Issue the certificate and install the controllers

Set enable_https to true in terraform.tfvars. Run terraform plan -out=https.tfplan and review before running terraform apply https.tfplan. ACM validates one hostname in the cluster region with a DNS CNAME. Leave it in place for renewal. If the CNAME already exists, verify ownership and reconcile state instead of overwriting it.

Both controllers use separate Pod Identity roles in kube-system. The [upstream ALB policy](https://github.com/kubernetes-sigs/aws-load-balancer-controller/blob/v2.14.0/docs/install/iam_policy.json) matches chart 1.14.0. Review its account-level permissions in an isolated training account. ExternalDNS chart 1.19.0 reads ALB Ingresses and can change records in the selected zone. Its domain filter is the shop hostname. TXT records mark ownership.

~~~bash
aws eks update-kubeconfig --region ap-south-1 --name devops-shop-dev
kubectl -n kube-system get deployments aws-load-balancer-controller external-dns
aws eks list-pod-identity-associations --region ap-south-1 --cluster-name devops-shop-dev
terraform output certificate_arn
~~~

## 3. Provision the public ALB with Terraform

Deploy the application privately first. Check that shop/frontend exposes port 8080, has ready endpoints and responds to GET /. Verify the hostname is safe to publish and that the controller can discover two public subnets. The GitHub Actions role needs permissions to read Services and manage Ingress in shop.

~~~bash
kubectl -n shop get svc frontend
kubectl -n shop get endpointslices -l kubernetes.io/service-name=frontend
kubectl -n shop get ingress
~~~

Only one system should own shop/frontend. If it already exists, stop managing it with kubectl or GitOps and import it into the Edge state with the flag enabled before applying. Do not separately apply frontend_ingress or the application Ingress template.

Change publish_frontend to true in infra/edge/frontend.auto.tfvars once ready. The existing main workflow sets enable_https=true. A merge to main triggers core and Edge apply. This publishes the app and incurs ALB charges. Terraform manages the Ingress, the AWS controller manages the ALB and pod targets, and ExternalDNS manages the hostname. Terraform waits for an address. Check target health and DNS separately.

~~~bash
kubectl -n shop get ingress frontend
terraform output -raw alb_dns_name
curl -I "https://$(terraform output -raw hostname)"
~~~

## Cleanup

Keep EKS and both controllers running while removing the Ingress. The normal edge-apply job rejects planned deletions. To remove just the ALB, set publish_frontend=false with enable_https=true and review a manual Terraform plan in the initialized Edge root. Apply only if the planned deletion is the intended Ingress. Verify ALB removal. ExternalDNS uses upsert-only, so review DNS records and remove only the shop records and their ownership TXT records. Leave ACM validation records under Terraform management. Destroy Edge before core. Destroying Edge can delete a hosted zone created by this stack.

