# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
variable "project_id" {
  description = "ID of the Vercel project that receives the environment variables"
  type        = string
}

variable "vercel_team_id" {
  description = "Vercel team ID owning the project"
  type        = string
}

variable "secrets" {
  description = "Sensitive environment variables: Vercel env var name => SSM SecureString parameter name. The module creates each parameter as a handle; its value is written out of band."
  type        = map(string)

  validation {
    condition     = alltrue([for name in values(var.secrets) : startswith(name, "/")])
    error_message = "Every SSM parameter name must start with \"/\"."
  }
}
