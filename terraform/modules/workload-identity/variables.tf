variable "name" {
  description = "Short name of the workload, used in the IAM role name."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster the workload runs in."
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace of the service account."
  type        = string
}

variable "service_account" {
  description = "Service account that receives the role."
  type        = string
}

variable "policy_json" {
  description = "IAM policy document with the only permissions this workload gets."
  type        = string
}
