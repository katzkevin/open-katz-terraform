# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
variable "user_name" {
  description = "IAM user name"
  type        = string
}

variable "path" {
  description = "IAM path for the user"
  type        = string
  default     = "/"
}

variable "user_tags" {
  description = "Tags applied to the IAM user"
  type        = map(string)
  default     = {}
}

variable "policy_json" {
  description = "IAM policy JSON granting this user its maximum permissions"
  type        = string
}

variable "policy_name" {
  description = "Name for the IAM policy (null uses `<user_name>-policy`)"
  type        = string
  default     = null
}

variable "policy_path" {
  description = "IAM path for the policy. Note: changing an existing policy's path or description forces replacement."
  type        = string
  default     = "/"
}

variable "policy_description" {
  description = "Description for the IAM policy"
  type        = string
  default     = null
}

variable "policy_tags" {
  description = "Tags applied to the IAM policy"
  type        = map(string)
  default     = {}
}

variable "use_as_permissions_boundary" {
  description = "Also set the policy as the user's permissions boundary (defense in depth against later policy attachments)"
  type        = bool
  default     = true
}

variable "attach_policy" {
  description = "Attach the policy to the user (disable only if the caller attaches policies itself)"
  type        = bool
  default     = true
}

variable "access_key_status" {
  description = "Access key status; set Inactive to disable credentials while preserving the user and key"
  type        = string
  default     = "Active"
  nullable    = false

  validation {
    condition     = contains(["Active", "Inactive"], var.access_key_status)
    error_message = "access_key_status must be Active or Inactive."
  }
}

variable "credentials_ssm_parameter" {
  description = "SSM SecureString parameter receiving one AWS credential_process-compatible JSON bundle (null to skip publishing)"
  type = object({
    name        = string
    description = optional(string)
    key_id      = optional(string)
    tags        = optional(map(string), {})
  })
  default = null
}

variable "access_key_id_ssm_parameter" {
  description = "DEPRECATED: legacy SSM String parameter receiving the access key ID; migrate to credentials_ssm_parameter or direct output delivery"
  type = object({
    name        = string
    description = optional(string)
    tags        = optional(map(string), {})
  })
  default = null
}

variable "secret_access_key_ssm_parameter" {
  description = "DEPRECATED: legacy SSM SecureString parameter receiving only the secret key; migrate to credentials_ssm_parameter or direct output delivery"
  type = object({
    name        = string
    description = optional(string)
    tags        = optional(map(string), {})
  })
  default = null
}
