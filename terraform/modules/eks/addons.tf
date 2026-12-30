# These run on every node, so they must exist before the first node joins.
resource "aws_eks_addon" "before_nodes" {
  for_each = toset(["vpc-cni", "kube-proxy", "eks-pod-identity-agent"])

  cluster_name  = aws_eks_cluster.this.name
  addon_name    = each.value
  addon_version = var.addon_versions[each.value]
}

# CoreDNS runs as normal pods, so it needs nodes to land on.
resource "aws_eks_addon" "coredns" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "coredns"
  addon_version = var.addon_versions["coredns"]

  depends_on = [aws_eks_node_group.system]
}
