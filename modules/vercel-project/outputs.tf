# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
output "project_id" {
  description = "Vercel project ID"
  value       = vercel_project.this.id
}

output "project_name" {
  description = "Vercel project name"
  value       = vercel_project.this.name
}

output "protection_bypass_secret" {
  description = "Auto-generated protection bypass secret (null unless protection_bypass_for_automation)"
  value       = vercel_project.this.protection_bypass_for_automation_secret
  sensitive   = true
}

output "ssm_project_id_path" {
  description = "SSM parameter where the project_id was written for CI consumption (null when disabled)"
  value       = var.project_id_ssm_parameter_name != null ? aws_ssm_parameter.vercel_project_id[0].name : null
}
