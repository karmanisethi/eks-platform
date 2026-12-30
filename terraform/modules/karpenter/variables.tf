variable "cluster_name" {
  description = "EKS cluster Karpenter launches nodes for."
  type        = string
}

variable "cluster_security_group_id" {
  description = "Cluster security group, tagged so Karpenter can find it."
  type        = string
}
