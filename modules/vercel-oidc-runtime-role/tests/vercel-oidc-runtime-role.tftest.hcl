# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
mock_provider "aws" {}

variables {
  role_name            = "example-dev-vercel-runtime"
  vercel_team_slug     = "example-team"
  vercel_project_name  = "example-dev"
  allowed_environments = ["production"]
  audience             = "sts.amazonaws.com"
}

run "team_scoped_sts_trust_is_exact" {
  command = plan

  assert {
    condition     = aws_iam_openid_connect_provider.vercel[0].url == "https://oidc.vercel.com/example-team"
    error_message = "The provider must use Vercel's team-scoped issuer."
  }

  assert {
    condition     = toset(aws_iam_openid_connect_provider.vercel[0].client_id_list) == toset(["sts.amazonaws.com"])
    error_message = "The provider must register the AWS STS audience by default."
  }

  assert {
    condition     = output.allowed_subjects == ["owner:example-team:project:example-dev:environment:production"]
    error_message = "The default trust must name the exact project and production environment."
  }

  assert {
    condition     = !strcontains(join("", output.allowed_subjects), "*")
    error_message = "Vercel runtime subjects must not contain wildcards."
  }

  assert {
    condition = (
      local.trust_conditions["oidc.vercel.com/example-team:aud"] == "sts.amazonaws.com" &&
      local.trust_conditions["oidc.vercel.com/example-team:sub"] == output.allowed_subjects
    )
    error_message = "The role trust must require the configured audience and exact subjects."
  }

  assert {
    condition     = length(aws_iam_role_policy.inline) == 0 && length(aws_iam_role_policy_attachment.managed) == 0
    error_message = "The module must not grant resource permissions unless the caller opts in."
  }

  assert {
    condition     = aws_iam_role.runtime.max_session_duration == 3600
    error_message = "The runtime role must default to a one-hour maximum session."
  }
}

run "multiple_environments_and_legacy_audience_are_explicit" {
  command = plan

  variables {
    allowed_environments = ["production", "preview"]
    audience             = "https://vercel.com/example-team"
    inline_policy_json   = jsonencode({ Version = "2012-10-17", Statement = [] })
    inline_policy_name   = "example-runtime-read"
    max_session_duration = 7200
    tags = {
      Environment = "dev"
    }
  }

  assert {
    condition = output.allowed_subjects == [
      "owner:example-team:project:example-dev:environment:preview",
      "owner:example-team:project:example-dev:environment:production",
    ]
    error_message = "Each allowed environment must produce one sorted exact subject."
  }

  assert {
    condition = (
      toset(aws_iam_openid_connect_provider.vercel[0].client_id_list) == toset(["https://vercel.com/example-team"]) &&
      local.trust_conditions["oidc.vercel.com/example-team:aud"] == "https://vercel.com/example-team"
    )
    error_message = "A legacy audience override must update both provider registration and role trust."
  }

  assert {
    condition = (
      length(aws_iam_role_policy.inline) == 1 &&
      aws_iam_role_policy.inline[0].name == "example-runtime-read" &&
      aws_iam_role.runtime.max_session_duration == 7200 &&
      aws_iam_role.runtime.tags.Environment == "dev"
    )
    error_message = "Inline permissions, session duration, and tags must remain caller-controlled."
  }
}

run "existing_provider_is_reused" {
  command = plan

  variables {
    create_oidc_provider = false
    oidc_provider_arn    = "arn:aws:iam::123456789012:oidc-provider/oidc.vercel.com/example-team"
    audience             = "https://vercel.com/example-team"
  }

  assert {
    condition     = length(aws_iam_openid_connect_provider.vercel) == 0
    error_message = "Provider reuse must not create a duplicate account-level provider."
  }

  assert {
    condition     = output.oidc_provider_arn == "arn:aws:iam::123456789012:oidc-provider/oidc.vercel.com/example-team"
    error_message = "Provider reuse must preserve the supplied provider ARN."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role.runtime.assume_role_policy).Statement[0].Effect == "Allow" &&
      jsondecode(aws_iam_role.runtime.assume_role_policy).Statement[0].Action == "sts:AssumeRoleWithWebIdentity" &&
      jsondecode(aws_iam_role.runtime.assume_role_policy).Statement[0].Principal.Federated == "arn:aws:iam::123456789012:oidc-provider/oidc.vercel.com/example-team" &&
      jsondecode(aws_iam_role.runtime.assume_role_policy).Statement[0].Condition.StringEquals["oidc.vercel.com/example-team:aud"] == "https://vercel.com/example-team" &&
      jsondecode(aws_iam_role.runtime.assume_role_policy).Statement[0].Condition.StringEquals["oidc.vercel.com/example-team:sub"] == ["owner:example-team:project:example-dev:environment:production"]
    )
    error_message = "The serialized IAM role trust must preserve the exact Vercel principal, action, audience, and subject."
  }
}

run "provider_reuse_requires_an_arn" {
  command = plan

  variables {
    create_oidc_provider = false
  }

  expect_failures = [var.oidc_provider_arn]
}

run "environments_are_restricted_to_vercel_values" {
  command = plan

  variables {
    allowed_environments = ["staging"]
  }

  expect_failures = [var.allowed_environments]
}

run "project_name_cannot_inject_subject_segments" {
  command = plan

  variables {
    vercel_project_name = "example:environment:production"
  }

  expect_failures = [var.vercel_project_name]
}
