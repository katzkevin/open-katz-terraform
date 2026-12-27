# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
variable "role_name" {
  description = "Name of the IAM role assumed by GitHub Actions"
  type        = string
}

variable "role_description" {
  description = "Description for the IAM role (null derives one from github_repo)"
  type        = string
  default     = null
}

variable "github_repo" {
  description = "GitHub repository in `owner/name` form whose workflows can assume this role"
  type        = string
}

variable "allowed_refs" {
  description = <<-EOT
    Sub claim patterns this role may be assumed from. Examples:
      ref:refs/heads/main
      ref:refs/heads/dev
      ref:refs/tags/v*
      pull_request          (matches `repo:owner/name:pull_request`)
      environment:prod      (matches deployments to a GitHub Environment)
  EOT
  type        = list(string)

  validation {
    condition     = length(var.allowed_refs) > 0
    error_message = "allowed_refs must contain at least one sub-claim pattern."
  }
}

variable "create_oidc_provider" {
  description = "Whether this module owns the account's GitHub OIDC provider. Exactly one Terraform root per account should set this true; others pass oidc_provider_arn."
  type        = bool
  default     = true
}

variable "oidc_provider_arn" {
  description = "Existing GitHub OIDC provider ARN (required when create_oidc_provider is false)"
  type        = string
  default     = null

  validation {
    condition     = var.create_oidc_provider || var.oidc_provider_arn != null
    error_message = "oidc_provider_arn is required when create_oidc_provider is false."
  }
}

variable "managed_policy_arns" {
  description = "Managed policy ARNs attached to the role (e.g. AdministratorAccess for account-scoped deploy roles)"
  type        = set(string)
  default     = []
}

variable "inline_policy_json" {
  description = "Project-specific inline policy JSON for the deploy path (null to skip)"
  type        = string
  default     = null
}

variable "inline_policy_name" {
  description = "Name for the inline policy (null uses `<role_name>-policy`)"
  type        = string
  default     = null
}

variable "deploy_access" {
  description = <<-EOT
    Base permissions for a role that runs `terraform apply` and deploys from
    GitHub Actions (null to skip). Grants: read and write on SSM parameters
    under `ssm_parameter_prefixes`, read on `shared_ssm_parameters`, KMS use
    through SSM, and Terraform state under `state_key_prefixes` in
    `state_bucket_name`. Add project-specific permissions with
    `inline_policy_json`.
  EOT
  type = object({
    ssm_parameter_prefixes = list(string)
    shared_ssm_parameters  = optional(list(string), [])
    state_bucket_name      = string
    state_key_prefixes     = list(string)
    state_kms_key_arn      = optional(string)
  })
  default = null

  validation {
    condition = var.deploy_access == null ? true : length(var.deploy_access.ssm_parameter_prefixes) > 0 && alltrue([
      for path in concat(var.deploy_access.ssm_parameter_prefixes, var.deploy_access.shared_ssm_parameters) :
      startswith(path, "/") && !endswith(path, "/")
    ])
    error_message = "ssm_parameter_prefixes must not be empty. SSM prefixes and parameter names must start with \"/\" and must not end with \"/\"."
  }

  validation {
    condition = var.deploy_access == null ? true : length(var.deploy_access.state_key_prefixes) > 0 && alltrue([
      for prefix in var.deploy_access.state_key_prefixes :
      !startswith(prefix, "/") && !endswith(prefix, "/")
    ])
    error_message = "state_key_prefixes must not be empty, and prefixes must not start or end with \"/\"."
  }
}
