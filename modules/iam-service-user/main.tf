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
# written by the caller; this module owns the user/key/SSM plumbing.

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
  user = aws_iam_user.this.name
}

# Optional handoff: publish the key pair to SSM so bootstrap scripts can fetch
# credentials without a human copying secrets around. The key ID is a plain
# String (it is not secret on its own); the secret key is a SecureString.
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
