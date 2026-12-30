# Code and plan only. This environment has never been applied.
locals {
  name = "eks-platform-prod"
}

module "network" {
  source = "../../modules/network"

  name               = local.name
  cluster_name       = local.name
  cidr               = "10.2.0.0/16"
  single_nat_gateway = false
}
