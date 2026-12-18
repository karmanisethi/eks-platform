variable "name" {
  description = "Name prefix for the VPC and its resources, e.g. eks-platform-dev."
  type        = string
}

variable "cidr" {
  description = "IPv4 CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "How many availability zones to spread subnets across."
  type        = number
  default     = 3

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "EKS needs at least 2 AZs, and this module supports up to 3."
  }
}

variable "cluster_name" {
  description = "EKS cluster name, used for the karpenter.sh/discovery subnet tag."
  type        = string
}

variable "single_nat_gateway" {
  description = "true: one shared NAT gateway (cheap, for dev). false: one per AZ (resilient, for prod)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags added to every resource."
  type        = map(string)
  default     = {}
}
