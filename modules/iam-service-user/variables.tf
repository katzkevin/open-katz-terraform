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

variable "access_key_id_ssm_parameter" {
  description = "SSM String parameter receiving the access key ID (null to skip publishing)"
  type = object({
    name        = string
    description = optional(string)
    tags        = optional(map(string), {})
  })
  default = null
}

variable "secret_access_key_ssm_parameter" {
  description = "SSM SecureString parameter receiving the secret access key (null to skip publishing)"
  type = object({
    name        = string
    description = optional(string)
    tags        = optional(map(string), {})
  })
  default = null
}
