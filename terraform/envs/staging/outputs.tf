output "vpc_id" {
  description = "ID of the staging VPC."
  value       = module.network.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs in staging."
  value       = module.network.private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs in staging."
  value       = module.network.public_subnet_ids
}

output "azs" {
  description = "Availability zones used in staging."
  value       = module.network.azs
}
