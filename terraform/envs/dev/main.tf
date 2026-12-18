locals {
  name = "eks-platform-dev"
}

module "network" {
  source = "../../modules/network"

  name               = local.name
  cluster_name       = local.name
  single_nat_gateway = true
}
