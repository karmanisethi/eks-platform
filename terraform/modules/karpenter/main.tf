# Supporting AWS infrastructure only: the controller role, the node role and
# access entry, and the queue that carries spot interruption notices. Karpenter
# itself is installed by ArgoCD.
module "karpenter" {
  source  = "terraform-aws-modules/eks/aws//modules/karpenter"
  version = "21.31.0"

  cluster_name    = var.cluster_name
  namespace       = "kube-system"
  service_account = "karpenter"

  iam_role_name            = "${var.cluster_name}-karpenter"
  iam_role_use_name_prefix = false

  node_iam_role_name            = "${var.cluster_name}-karpenter-node"
  node_iam_role_use_name_prefix = false

  queue_name = "${var.cluster_name}-karpenter"
}

# EKS creates this security group, so the discovery tag is added separately.
# Without it Karpenter finds no security group and launches nothing.
resource "aws_ec2_tag" "cluster_security_group" {
  resource_id = var.cluster_security_group_id
  key         = "karpenter.sh/discovery"
  value       = var.cluster_name
}
