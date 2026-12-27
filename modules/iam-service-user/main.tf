# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
terraform {
  required_version = ">= 1.13"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
  }
}

# Static-credential IAM user for contexts that cannot assume roles: cloud
# coding agents (Codex Cloud), local Bedrock development, etc. The policy is
# written by the caller; this module owns the user, access key, and optional
# encrypted credential handoff.

resource "aws_iam_policy" "this" {
  name        = coalesce(var.policy_name, "${var.user_name}-policy")
  path        = var.policy_path
  description = var.policy_description
  policy      = var.policy_json
  tags        = var.policy_tags
}

resource "aws_iam_user" "this" {
  name                 = var.user_name
  path                 = var.path
  permissions_boundary = var.use_as_permissions_boundary ? aws_iam_policy.this.arn : null
  tags                 = var.user_tags
}

resource "aws_iam_user_policy_attachment" "this" {
  count = var.attach_policy ? 1 : 0

  user       = aws_iam_user.this.name
  policy_arn = aws_iam_policy.this.arn
}

resource "aws_iam_access_key" "this" {
  user   = aws_iam_user.this.name
  status = var.access_key_status
}

# Optional pull-based handoff. The value follows the AWS credential_process
# JSON shape so consumers receive the rotating ID and secret as one encrypted
# unit instead of coordinating two independently mutable parameters.
resource "aws_ssm_parameter" "credentials" {
  count = var.credentials_ssm_parameter != null ? 1 : 0

  name        = var.credentials_ssm_parameter.name
  description = var.credentials_ssm_parameter.description
  type        = "SecureString"
  value = jsonencode({
    Version         = 1
    AccessKeyId     = aws_iam_access_key.this.id
    SecretAccessKey = aws_iam_access_key.this.secret
  })
  key_id = var.credentials_ssm_parameter.key_id
  tags   = var.credentials_ssm_parameter.tags
}

# Preserve legacy resource addresses until callers switch to the encrypted
# bundle or direct delivery from the sensitive outputs.
resource "aws_ssm_parameter" "access_key_id" {
  count = var.access_key_id_ssm_parameter != null ? 1 : 0

  name        = var.access_key_id_ssm_parameter.name
  description = var.access_key_id_ssm_parameter.description
  type        = "String"
  value       = aws_iam_access_key.this.id
  tags        = var.access_key_id_ssm_parameter.tags
}

resource "aws_ssm_parameter" "secret_access_key" {
  count = var.secret_access_key_ssm_parameter != null ? 1 : 0

  name        = var.secret_access_key_ssm_parameter.name
  description = var.secret_access_key_ssm_parameter.description
  type        = "SecureString"
  value       = aws_iam_access_key.this.secret
  tags        = var.secret_access_key_ssm_parameter.tags
}
