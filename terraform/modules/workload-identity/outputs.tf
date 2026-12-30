output "role_name" {
  description = "Name of the IAM role the workload uses."
  value       = aws_iam_role.this.name
}
