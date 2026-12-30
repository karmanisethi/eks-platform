output "vpc_id" {
  description = "ID of the prod VPC."
  value       = module.network.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs in prod."
  value       = module.network.private_subnet_ids
}

output "public_subnet_ids" {
  description = "Public subnet IDs in prod."
  value       = module.network.public_subnet_ids
}

output "azs" {
  description = "Availability zones used in prod."
  value       = module.network.azs
}
