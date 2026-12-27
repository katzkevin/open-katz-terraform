# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
output "role_arn" {
  description = "ARN of the Vercel runtime role"
  value       = aws_iam_role.runtime.arn
}

output "role_name" {
  description = "Name of the Vercel runtime role"
  value       = aws_iam_role.runtime.name
}

output "oidc_provider_arn" {
  description = "ARN of the Vercel team OIDC provider in use"
  value       = local.oidc_provider_arn
}

output "issuer_url" {
  description = "Team-scoped Vercel OIDC issuer URL"
  value       = local.issuer_url
}

output "audience" {
  description = "OIDC audience that the runtime must request"
  value       = var.audience
}

output "allowed_subjects" {
  description = "Exact Vercel OIDC subjects trusted by the role"
  value       = local.allowed_subjects
}
