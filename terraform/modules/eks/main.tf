data "aws_iam_policy_document" "cluster_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "cluster" {
  name               = "${var.cluster_name}-cluster"
  assume_role_policy = data.aws_iam_policy_document.cluster_assume.json
}

resource "aws_iam_role_policy_attachment" "cluster" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

# EKS creates this log group itself if it is missing, and then terraform
# destroy leaves it behind. Owning it here means destroy removes it.
# 0017: no customer KMS key, logs are kept for 1 day in a demo cluster.
#trivy:ignore:AVD-AWS-0017
resource "aws_cloudwatch_log_group" "cluster" {
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = var.log_retention_days
}

# 0038: api, audit and authenticator logs are on. Scheduler and controller
#       manager logs add cost and are not needed for a demo cluster.
# 0039: EKS 1.28+ encrypts Kubernetes API data with an AWS owned key by
#       default. A customer key adds cost and is not needed here.
# 0040: the public endpoint only accepts the CIDRs in public_access_cidrs,
#       which rejects 0.0.0.0/0. Private access is on as well.
# 0041: flags any public CIDR. Dev allows a single /32, the build machine.
#trivy:ignore:AVD-AWS-0041
#trivy:ignore:AVD-AWS-0038
#trivy:ignore:AVD-AWS-0039
#trivy:ignore:AVD-AWS-0040
resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  role_arn = aws_iam_role.cluster.arn
  version  = var.kubernetes_version

  enabled_cluster_log_types = ["api", "audit", "authenticator"]

  # Add-ons are managed explicitly, so EKS must not install its own copies.
  bootstrap_self_managed_addons = false

  # Access comes only from access entries. The creator gets no hidden admin.
  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }

  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = var.public_access_cidrs
  }

  # Never roll into extended support, which costs $0.60/hr instead of $0.10.
  upgrade_policy {
    support_type = "STANDARD"
  }

  depends_on = [
    aws_iam_role_policy_attachment.cluster,
    aws_cloudwatch_log_group.cluster,
  ]
}
