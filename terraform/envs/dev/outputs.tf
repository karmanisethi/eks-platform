output "vpc_id" {
  description = "ID of the dev VPC."
  value       = module.network.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs in dev."
  value       = module.network.private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs in dev."
  value       = module.network.public_subnet_ids
}

output "azs" {
  description = "Availability zones used in dev."
  value       = module.network.azs
}
