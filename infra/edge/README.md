# DNS and HTTPS for the shop

This optional Terraform root uses its own state. Apply the parent infra project first. Keep its EKS Pod Identity agent running. Use an AWS CLI profile with EKS admin access and IAM permissions including PassRole. Run from the allowed workstation IP. Route 53 zones, load balancers and traffic can incur charges.

## 1. Select the public zone

From infra/edge copy terraform.tfvars.example to terraform.tfvars. Enter the same AWS account ID and region as the cluster. The storefront uses the zone apex (hemant-h.shop by default). Students must set domain to a public zone they control. Check existing apex A and AAAA records before publishing to avoid redirecting another site. Leave create_zone false to look up a single existing public zone in this account. Use true only to create a new zone. Keep this setting unchanged after creation.

For remote state copy backend.tf.example to backend.tf before initialization and pass -backend-config="bucket=YOUR_BUCKET" to terraform init. Never share the parent state key. Otherwise use persistent, private local state.

~~~bash
terraform init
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

## 3. Publish only when the frontend is ready

The Terraform output creates no Ingress by itself. Confirm the cluster context and a healthy shop/frontend ClusterIP Service on port 8080. Inspect the generated YAML first. Applying it creates a public ALB and redirects HTTP to HTTPS. ExternalDNS uses the Ingress host and ALB address to publish DNS.

~~~bash
kubectl -n shop get service frontend
terraform output -raw frontend_ingress
terraform output -raw frontend_ingress | kubectl apply -f -
kubectl -n shop get ingress frontend
curl -I "https://$(terraform output -raw hostname)"
~~~

## Cleanup

Delete the frontend Ingress first and wait for the ALB to disappear. ExternalDNS uses upsert-only. Review and remove only the shop DNS records and their ownership TXT records. Leave the ACM proof for Terraform. Destroy this edge stack before destroying EKS. A zone created here is managed by this state, so keep the state if retaining that zone. An existing zone selected by lookup is never deleted by this stack.
