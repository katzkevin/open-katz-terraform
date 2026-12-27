# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
output "user_name" {
  description = "IAM user name"
  value       = aws_iam_user.this.name
}

output "user_arn" {
  description = "IAM user ARN"
  value       = aws_iam_user.this.arn
}

output "policy_arn" {
  description = "ARN of the user's policy (also the permissions boundary when enabled)"
  value       = aws_iam_policy.this.arn
}

output "access_key_id" {
  description = "Access key ID"
  value       = aws_iam_access_key.this.id
  sensitive   = true
}

output "secret_access_key" {
  description = "Secret access key"
  value       = aws_iam_access_key.this.secret
  sensitive   = true
}

output "credentials_ssm_parameter_name" {
  description = "SSM SecureString parameter containing the credential bundle (null when publishing is disabled)"
  value       = var.credentials_ssm_parameter != null ? aws_ssm_parameter.credentials[0].name : null
}

output "credentials_ssm_parameters" {
  description = "DEPRECATED: legacy split SSM parameter names (entries null when publishing is disabled)"
  value = {
    access_key_id     = var.access_key_id_ssm_parameter != null ? aws_ssm_parameter.access_key_id[0].name : null
    secret_access_key = var.secret_access_key_ssm_parameter != null ? aws_ssm_parameter.secret_access_key[0].name : null
  }
}
