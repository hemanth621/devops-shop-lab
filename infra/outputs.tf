output "cluster_name" { value = module.cluster.cluster_name }
output "vpc_id" { value = module.network.vpc_id }
output "repositories" { value = module.registry.repositories }
