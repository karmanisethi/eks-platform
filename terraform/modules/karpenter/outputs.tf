output "queue_name" {
  description = "Interruption queue, set in the Karpenter Helm values."
  value       = module.karpenter.queue_name
}

output "node_role_name" {
  description = "Role for Karpenter nodes, set in the EC2NodeClass."
  value       = module.karpenter.node_iam_role_name
}
