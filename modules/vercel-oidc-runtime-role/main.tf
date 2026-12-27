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

locals {
  issuer_url       = "https://oidc.vercel.com/${var.vercel_team_slug}"
  issuer_condition = trimprefix(local.issuer_url, "https://")
  oidc_provider_arn = var.create_oidc_provider ? (
    aws_iam_openid_connect_provider.vercel[0].arn
  ) : var.oidc_provider_arn
  allowed_subjects = [
    for environment in sort(tolist(var.allowed_environments)) :
    "owner:${var.vercel_team_slug}:project:${var.vercel_project_name}:environment:${environment}"
  ]
  trust_conditions = {
    "${local.issuer_condition}:aud" = var.audience
    "${local.issuer_condition}:sub" = local.allowed_subjects
  }
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = local.oidc_provider_arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = local.trust_conditions
      }
    }]
  })
}

# Vercel's team issuer is account-global for a team. Exactly one Terraform root
# per AWS account/team pair should own the provider; other roles reuse its ARN.
resource "aws_iam_openid_connect_provider" "vercel" {
  count = var.create_oidc_provider ? 1 : 0

  url            = local.issuer_url
  client_id_list = [var.audience]

  tags = var.tags

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_iam_role" "runtime" {
  name                 = var.role_name
  description          = coalesce(var.role_description, "Vercel runtime access for ${var.vercel_project_name}")
  assume_role_policy   = local.assume_role_policy
  max_session_duration = var.max_session_duration
  tags                 = var.tags
}

resource "aws_iam_role_policy_attachment" "managed" {
  for_each = var.managed_policy_arns

  role       = aws_iam_role.runtime.name
  policy_arn = each.value
}

# Resource permissions remain with the consumer because the source of truth
# and least-privilege resource ARNs are project-specific.
resource "aws_iam_role_policy" "inline" {
  count = var.inline_policy_json != null ? 1 : 0

  name   = coalesce(var.inline_policy_name, "${var.role_name}-policy")
  role   = aws_iam_role.runtime.id
  policy = var.inline_policy_json
}
