# One-time S3 state setup

Use Terraform 1.10 or newer and an authenticated AWS CLI profile. Work in Bash from the repository root. Use a dedicated AWS account or separate bucket per student. The two stacks share one bucket per lab and use the default workspace.

| Directory | S3 key in ap-south-1 |
| --- | --- |
| infra | devops-shop-lab/dev/terraform.tfstate |
| infra/edge | devops-shop-lab/dev/edge.tfstate |

## Choose the bucket

If you already have state in S3, keep the original bucket, keys and workspace. Skip creation and export TF_STATE_BUCKET with that bucket name. Verify the bucket owner, Mumbai region, encryption, versioning and public access block before use. If you already have an ignored backend.tf, back it up outside Git and compare it with the new tracked file before pulling.

For a new lab, run the following once on a persistent secure workstation. Substitute the expected account ID, compare it with the caller identity and review the plan before confirming apply. S3 storage and requests incur charges.

~~~bash
aws sts get-caller-identity
terraform -chdir=infra/bootstrap init
terraform -chdir=infra/bootstrap plan -var='account_id=123456789012' -out=bucket.tfplan
terraform -chdir=infra/bootstrap apply bucket.tfplan
export TF_STATE_BUCKET=$(terraform -chdir=infra/bootstrap output -raw bucket_name)
~~~

Keep the bootstrap state securely backed up outside Git. It is local so the bucket can be created before either application stack initializes. The bucket survives lab teardown. Never delete it while state is in use. Re-export TF_STATE_BUCKET in each new shell.

## Initialize new stacks

~~~bash
terraform -chdir=infra init -backend-config="bucket=${TF_STATE_BUCKET:?Set TF_STATE_BUCKET}"
terraform -chdir=infra/edge init -backend-config="bucket=${TF_STATE_BUCKET:?Set TF_STATE_BUCKET}"
~~~

For an existing local deployment, stop concurrent runs and back up local state first. In the original working directory for each stack, add -migrate-state to its init command above. Confirm the source and destination before accepting the copy. Never overwrite a populated destination. Compare terraform state list before and after, then review the plan before applying. Do not migrate an already remote deployment just to enable locking.

## Access and checks

Give the deployment role s3:ListBucket for the relevant prefixes and s3:GetObject and s3:PutObject on both state objects. Grant s3:GetObject, s3:PutObject and s3:DeleteObject on each corresponding .tflock object. Keep state deletion permissions separate. Both stacks use native S3 locking. No DynamoDB table is needed.

For validation in a fresh checkout without live state access, use terraform init -backend=false followed by terraform validate and terraform test in each root. The tests mock AWS. Do not commit credentials, plans, state or .terraform directories.
