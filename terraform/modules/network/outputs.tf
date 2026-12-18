output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs, where EKS nodes run."
  value       = module.vpc.private_subnets
}

output "public_subnet_ids" {
  description = "Public subnet IDs, for internet-facing load balancers and the NAT gateway."
  value       = module.vpc.public_subnets
}

output "azs" {
  description = "Availability zones the subnets are spread across."
  value       = local.azs
}
