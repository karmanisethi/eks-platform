variable "api_allowed_cidrs" {
  description = "CIDRs allowed to reach the cluster API. Set in local.auto.tfvars, which git ignores."
  type        = list(string)
}

# The role p1-devbox runs as. Looked up by name so no account ID is committed.
data "aws_iam_role" "devbox" {
  name = "p1-devbox-terraform"
}

module "eks" {
  source = "../../modules/eks"

  cluster_name        = local.name
  kubernetes_version  = "1.36"
  log_retention_days  = 90
  node_instance_types = ["t3.large"]
  node_count          = 3
  subnet_ids          = module.network.private_subnet_ids
  public_access_cidrs = var.api_allowed_cidrs

  admin_principal_arns = {
    devbox = data.aws_iam_role.devbox.arn
  }

  addon_versions = {
    "vpc-cni"                = "v1.23.4-eksbuild.3"
    "kube-proxy"             = "v1.36.0-eksbuild.71"
    "eks-pod-identity-agent" = "v1.4.1-eksbuild.3"
    "coredns"                = "v1.14.7-eksbuild.42"
  }

  # Nodes need the NAT route to join, and must be gone before it is destroyed.
  # Subnet IDs alone do not tell Terraform that.
  depends_on = [module.network]
}

output "cluster_name" {
  description = "Name of the prod EKS cluster."
  value       = module.eks.cluster_name
}
