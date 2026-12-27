variable "account_id" {
  type = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Enter the 12-digit lab account ID."
  }
}
variable "region" { default = "ap-south-1" }
variable "cluster_name" { default = "devops-shop-dev" }
variable "domain" {
  type    = string
  default = "hemant-h.shop"
  validation {
    condition     = length(var.domain) < 249 && length(split(".", var.domain)) >= 2 && alltrue([for label in split(".", var.domain) : can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", label))])
    error_message = "Use a lowercase zone name without a trailing dot."
  }
}
variable "create_zone" { default = false }
variable "enable_https" { default = false }
locals { host = format("shop.%s", var.domain) }
output "hostname" { value = local.host }
output "name_servers" { value = module.zone.servers }
output "certificate_arn" { value = one(module.certificate[*].arn) }
