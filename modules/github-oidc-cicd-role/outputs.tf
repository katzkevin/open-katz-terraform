# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
output "role_arn" {
  description = "ARN of the GitHub Actions CI/CD role — paste into the workflow's AWS_ROLE_TO_ASSUME"
  value       = aws_iam_role.cicd.arn
}

output "role_name" {
  description = "Name of the GitHub Actions CI/CD role"
  value       = aws_iam_role.cicd.name
}

output "oidc_provider_arn" {
  description = "ARN of the GitHub OIDC provider in use"
  value       = local.oidc_provider_arn
}
