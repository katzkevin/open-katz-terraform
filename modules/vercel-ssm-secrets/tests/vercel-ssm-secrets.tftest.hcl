# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
# Terraform's mock providers do not support ephemeral resources, so these runs
# plan against the real AWS provider with synthetic credentials. Planning new
# handles makes no API call: the ephemeral read is deferred until the handle
# ARN is known at apply.
provider "aws" {
  region                      = "us-east-2"
  access_key                  = "synthetic"
  secret_key                  = "synthetic"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
}

mock_provider "vercel" {}

variables {
  project_id     = "synthetic-vercel-project-id"
  vercel_team_id = "synthetic-vercel-team-id"
  secrets = {
    AUTH_SECRET = "/example/dev/web/auth_secret"
  }
}

run "secret_values_stay_out_of_state" {
  command = plan

  assert {
    condition     = aws_ssm_parameter.handle["AUTH_SECRET"].type == "SecureString" && aws_ssm_parameter.handle["AUTH_SECRET"].name == "/example/dev/web/auth_secret"
    error_message = "Each secret must be a SecureString handle at the caller's parameter name."
  }

  assert {
    condition     = vercel_project_environment_variable.secret["AUTH_SECRET"].value == null && vercel_project_environment_variable.secret["AUTH_SECRET"].sensitive
    error_message = "The Vercel variable must be sensitive and must not carry its value in state."
  }
}

run "parameter_names_must_be_absolute" {
  command = plan

  variables {
    secrets = {
      AUTH_SECRET = "example/dev/web/auth_secret"
    }
  }

  expect_failures = [var.secrets]
}
