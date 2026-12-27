variable "name" { type = string }
variable "kubernetes_version" { type = string }
variable "admin_cidr" { type = string }
variable "vpc_id" { type = string }
variable "private_subnets" { type = list(string) }
variable "ebs_role_arn" { type = string }
