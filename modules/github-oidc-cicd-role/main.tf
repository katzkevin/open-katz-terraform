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

# GitHub OIDC provider — single per account, so creation is optional: exactly
# one root per account should own it and export its ARN for the others. The
# thumbprint list is empty by design: AWS validates GitHub's TLS chain via the
# trusted root CAs (since 2023-07-06), and listing thumbprints causes drift
# each time GitHub rotates.
resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_oidc_provider ? 1 : 0

  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

locals {
  oidc_provider_arn = var.create_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : var.oidc_provider_arn
}

# Trust policy: only the configured GitHub repo, only the configured refs
data "aws_iam_policy_document" "trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = [for ref in var.allowed_refs : "repo:${var.github_repo}:${ref}"]
    }
  }
}

resource "aws_iam_role" "cicd" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.trust.json
  description        = coalesce(var.role_description, "GitHub Actions deploys for ${var.github_repo}")
}

resource "aws_iam_role_policy_attachment" "managed" {
  for_each = var.managed_policy_arns

  role       = aws_iam_role.cicd.name
  policy_arn = each.value
}

# Project-specific deploy permissions stay in the caller: build the policy
# document next to the resources it grants access to and pass the JSON in.
resource "aws_iam_role_policy" "inline" {
  count = var.inline_policy_json != null ? 1 : 0

  name   = coalesce(var.inline_policy_name, "${var.role_name}-policy")
  role   = aws_iam_role.cicd.id
  policy = var.inline_policy_json
}

data "aws_caller_identity" "current" {
  count = var.deploy_access != null ? 1 : 0
}

# Built with jsonencode, not aws_iam_policy_document, so the rendered policy is
# known at plan time and the tests can assert on it.
resource "aws_iam_role_policy" "deploy_access" {
  count = var.deploy_access != null ? 1 : 0

  name = "${var.role_name}-deploy-access"
  role = aws_iam_role.cicd.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      for statement in [
        {
          Sid      = "IdentifyCaller"
          Effect   = "Allow"
          Action   = ["sts:GetCallerIdentity"]
          Resource = ["*"]
        },
        {
          Sid    = "ReadParameters"
          Effect = "Allow"
          Action = [
            "ssm:GetParameter",
            "ssm:GetParameters",
            "ssm:GetParametersByPath",
          ]
          Resource = concat(
            [for prefix in var.deploy_access.ssm_parameter_prefixes : "arn:aws:ssm:*:${local.deploy_account_id}:parameter${prefix}/*"],
            [for name in var.deploy_access.shared_ssm_parameters : "arn:aws:ssm:*:${local.deploy_account_id}:parameter${name}"],
          )
        },
        {
          Sid    = "ManageParameters"
          Effect = "Allow"
          Action = [
            "ssm:AddTagsToResource",
            "ssm:DeleteParameter",
            "ssm:GetParameterHistory",
            "ssm:ListTagsForResource",
            "ssm:PutParameter",
            "ssm:RemoveTagsFromResource",
          ]
          Resource = [for prefix in var.deploy_access.ssm_parameter_prefixes : "arn:aws:ssm:*:${local.deploy_account_id}:parameter${prefix}/*"]
        },
        {
          Sid      = "DescribeParameters"
          Effect   = "Allow"
          Action   = ["ssm:DescribeParameters"]
          Resource = ["*"]
        },
        {
          # Decrypt reads SecureStrings; Encrypt and GenerateDataKey create
          # them. Scoped to calls made through SSM in this account.
          Sid    = "KmsThroughSsm"
          Effect = "Allow"
          Action = [
            "kms:Decrypt",
            "kms:Encrypt",
            "kms:GenerateDataKey",
          ]
          Resource = ["*"]
          Condition = {
            StringEquals = { "kms:CallerAccount" = [local.deploy_account_id] }
            StringLike   = { "kms:ViaService" = ["ssm.*.amazonaws.com"] }
          }
        },
        {
          Sid      = "TerraformStateList"
          Effect   = "Allow"
          Action   = ["s3:ListBucket"]
          Resource = ["arn:aws:s3:::${var.deploy_access.state_bucket_name}"]
          Condition = {
            StringLike = { "s3:prefix" = [for prefix in var.deploy_access.state_key_prefixes : "${prefix}/*"] }
          }
        },
        {
          # DeleteObject removes the S3 lockfile written by `use_lockfile`.
          Sid    = "TerraformStateObjects"
          Effect = "Allow"
          Action = [
            "s3:DeleteObject",
            "s3:GetObject",
            "s3:PutObject",
          ]
          Resource = [for prefix in var.deploy_access.state_key_prefixes : "arn:aws:s3:::${var.deploy_access.state_bucket_name}/${prefix}/*"]
        },
        {
          Sid    = "TerraformStateKms"
          Effect = "Allow"
          Action = [
            "kms:Decrypt",
            "kms:DescribeKey",
            "kms:Encrypt",
            "kms:GenerateDataKey",
          ]
          Resource = [var.deploy_access.state_kms_key_arn]
        },
      ] : statement
      if statement.Sid != "TerraformStateKms" || var.deploy_access.state_kms_key_arn != null
    ]
  })
}

locals {
  deploy_account_id = one(data.aws_caller_identity.current[*].account_id)
}
