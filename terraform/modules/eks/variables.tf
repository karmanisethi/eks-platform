variable "cluster_name" {
  description = "Name of the EKS cluster. Must match the karpenter.sh/discovery tag set by the network module."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes minor version, for example 1.36. See ADR 0009."
  type        = string

  validation {
    condition     = can(regex("^1\\.[0-9]{2}$", var.kubernetes_version))
    error_message = "Use a minor version such as 1.36."
  }
}

variable "subnet_ids" {
  description = "Private subnets for the control plane network interfaces."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "EKS needs subnets in at least two availability zones."
  }
}

variable "public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint. No default on purpose, so it is never left open."
  type        = list(string)

  validation {
    condition = length(var.public_access_cidrs) > 0 && alltrue([
      for c in var.public_access_cidrs : can(cidrhost(c, 0)) && c != "0.0.0.0/0"
    ])
    error_message = "Give at least one valid CIDR, and never 0.0.0.0/0."
  }
}

variable "log_retention_days" {
  description = "Days to keep control plane logs in CloudWatch."
  type        = number
  default     = 1
}

variable "admin_principal_arns" {
  description = "IAM principals that get cluster admin, as a map of short name to ARN."
  type        = map(string)

  validation {
    condition     = length(var.admin_principal_arns) > 0
    error_message = "Name at least one admin, or nobody can reach the cluster."
  }
}

variable "node_instance_types" {
  description = "Instance types for the system node group."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_count" {
  description = "Number of system nodes. Karpenter adds workload nodes on top of these."
  type        = number
  default     = 2
}

variable "addon_versions" {
  description = "Pinned version for each EKS add-on, keyed by add-on name."
  type        = map(string)

  validation {
    condition = alltrue([
      for n in ["vpc-cni", "kube-proxy", "eks-pod-identity-agent", "coredns"] : contains(keys(var.addon_versions), n)
    ])
    error_message = "Pin all four: vpc-cni, kube-proxy, eks-pod-identity-agent, coredns."
  }
}
