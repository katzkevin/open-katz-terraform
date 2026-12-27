# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
variable "role_name" {
  description = "Name of the IAM role assumed by the Vercel Function runtime"
  type        = string

  validation {
    condition     = length(trimspace(var.role_name)) > 0
    error_message = "role_name must not be empty."
  }
}

variable "role_description" {
  description = "Description for the IAM role (null derives one from vercel_project_name)"
  type        = string
  default     = null
}

variable "vercel_team_slug" {
  description = "Vercel team slug used by the team-scoped OIDC issuer and token subject"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", var.vercel_team_slug))
    error_message = "vercel_team_slug must be a lowercase Vercel slug."
  }
}

variable "vercel_project_name" {
  description = "Exact Vercel project name used in the OIDC token subject"
  type        = string

  validation {
    condition = (
      length(var.vercel_project_name) <= 100 &&
      can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", var.vercel_project_name))
    )
    error_message = "vercel_project_name must be a lowercase Vercel project name of at most 100 letters, digits, or non-edge dashes."
  }
}

variable "allowed_environments" {
  description = "Vercel environments allowed to assume the role"
  type        = set(string)

  validation {
    condition = (
      length(var.allowed_environments) > 0 &&
      length(setsubtract(var.allowed_environments, toset(["development", "preview", "production"]))) == 0
    )
    error_message = "allowed_environments must contain one or more of development, preview, or production."
  }
}

variable "audience" {
  description = "OIDC audience registered with AWS and requested by the Vercel AWS credentials provider"
  type        = string

  validation {
    condition     = length(trimspace(var.audience)) > 0
    error_message = "audience must not be empty."
  }
}

variable "create_oidc_provider" {
  description = "Whether this module owns the account's Vercel team OIDC provider"
  type        = bool
  default     = true
}

variable "oidc_provider_arn" {
  description = "Existing Vercel team OIDC provider ARN (required when create_oidc_provider is false)"
  type        = string
  default     = null

  validation {
    condition     = var.create_oidc_provider || var.oidc_provider_arn != null
    error_message = "oidc_provider_arn is required when create_oidc_provider is false."
  }
}

variable "managed_policy_arns" {
  description = "Managed IAM policy ARNs attached to the runtime role"
  type        = set(string)
  default     = []
}

variable "inline_policy_json" {
  description = "Project-specific least-privilege inline policy JSON (null to skip)"
  type        = string
  default     = null
}

variable "inline_policy_name" {
  description = "Inline policy name (null uses <role_name>-policy)"
  type        = string
  default     = null
}

variable "max_session_duration" {
  description = "Maximum role session duration in seconds"
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_duration >= 3600 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 3600 and 43200 seconds."
  }
}

variable "tags" {
  description = "Tags applied to the OIDC provider and runtime role"
  type        = map(string)
  default     = {}
}
