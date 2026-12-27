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
