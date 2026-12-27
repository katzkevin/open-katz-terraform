# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
variable "project_name" {
  description = "Name of the Vercel project (e.g., example-app or example-app-dev)"
  type        = string
}

variable "production_branch" {
  description = "Git branch that maps to the project's production deployment"
  type        = string
}

variable "github_repo" {
  description = "GitHub repository in `owner/name` form linked to the Vercel project"
  type        = string
}

variable "vercel_team_id" {
  description = "Vercel team ID owning the project"
  type        = string
}

variable "framework" {
  description = "Vercel framework preset"
  type        = string
  default     = "nextjs"
}

variable "git_lfs" {
  description = "Whether the linked repository uses Git LFS"
  type        = bool
  default     = false
}

variable "git_comments" {
  description = "Vercel Git comment settings. Set both values false to silence PR/commit comments; null leaves Vercel defaults."
  type = object({
    on_commit       = bool
    on_pull_request = bool
  })
  default = null
}

variable "root_directory" {
  description = "Directory within the repository that contains the app (null for repo root)"
  type        = string
  default     = null
}

variable "ignore_command" {
  description = "Vercel ignore-build command. Use `exit 1`-style commands to suppress unwanted Git-integration builds (null leaves Vercel defaults)"
  type        = string
  default     = null
}

variable "vercel_authentication_deployment_type" {
  description = "Vercel deployment protection mode (`none`, `standard_protection`, ...)"
  type        = string
  default     = "none"
}

variable "protection_bypass_for_automation" {
  description = "Generate a protection-bypass secret so CI/E2E can reach protected deployments"
  type        = bool
  default     = true
}

variable "automatically_expose_system_environment_variables" {
  description = "Expose Vercel system env vars (VERCEL_REGION, VERCEL_ENV, VERCEL_URL, ...) to builds and functions. null leaves the project setting unmanaged."
  type        = bool
  default     = null
}

variable "custom_domains" {
  description = "Custom domains attached to the Vercel project"
  type        = set(string)
  default     = []
}

variable "sensitive_env_vars" {
  description = "Runtime environment variables stored on Vercel as sensitive. Values may carry Terraform sensitivity (e.g. from SSM data sources); keys must be plain strings."
  type        = map(string)
  default     = {}
}

variable "non_sensitive_env_vars" {
  description = "Runtime environment variables stored on Vercel as plain text (e.g. NEXT_PUBLIC_* values)"
  type        = map(string)
  default     = {}
}

variable "env_var_targets" {
  description = "Vercel deployment targets that receive the environment variables"
  type        = list(string)
  default     = ["production"]
}

variable "project_id_ssm_parameter_name" {
  description = "SSM parameter name that receives the Vercel project ID for CI handoff (null to skip)"
  type        = string
  default     = null
}

variable "project_id_ssm_parameter_description" {
  description = "Description for the project-ID SSM parameter (null uses a sensible default)"
  type        = string
  default     = null
}

variable "connect_git_repository" {
  description = "Link the project to GitHub at creation. Disable for CLI-only deployments that do not use Vercel Git integration. Existing links are ignored by lifecycle and are not removed."
  type        = bool
  default     = true
}

variable "node_version" {
  description = "Node.js runtime version for the project. Null preserves the provider default for existing callers."
  type        = string
  default     = null
}
