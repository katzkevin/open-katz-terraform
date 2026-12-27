# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }
}

variables {
  role_name            = "example-cicd-role"
  github_repo          = "example-owner/example"
  allowed_refs         = ["ref:refs/heads/main"]
  create_oidc_provider = false
  oidc_provider_arn    = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
}

run "deploy_access_is_opt_in" {
  command = plan

  assert {
    condition     = length(aws_iam_role_policy.deploy_access) == 0
    error_message = "Existing callers must not gain a policy they did not ask for."
  }
}

run "deploy_access_is_scoped_to_the_project" {
  command = plan

  variables {
    deploy_access = {
      ssm_parameter_prefixes = ["/example"]
      shared_ssm_parameters  = ["/shared/vercel_api_token"]
      state_bucket_name      = "example-state"
      state_key_prefixes     = ["projects/example/environments/prod"]
      state_kms_key_arn      = "arn:aws:kms:us-east-2:123456789012:key/synthetic"
    }
  }

  assert {
    condition = {
      for s in jsondecode(aws_iam_role_policy.deploy_access[0].policy).Statement : s.Sid => s.Resource
      } == {
      IdentifyCaller = ["*"]
      ReadParameters = [
        "arn:aws:ssm:*:123456789012:parameter/example/*",
        "arn:aws:ssm:*:123456789012:parameter/shared/vercel_api_token",
      ]
      ManageParameters      = ["arn:aws:ssm:*:123456789012:parameter/example/*"]
      DescribeParameters    = ["*"]
      KmsThroughSsm         = ["*"]
      TerraformStateList    = ["arn:aws:s3:::example-state"]
      TerraformStateObjects = ["arn:aws:s3:::example-state/projects/example/environments/prod/*"]
      TerraformStateKms     = ["arn:aws:kms:us-east-2:123456789012:key/synthetic"]
    }
    error_message = "The deploy policy must grant exactly the project's parameters and state."
  }

  assert {
    condition = one([
      for s in jsondecode(aws_iam_role_policy.deploy_access[0].policy).Statement : s.Condition if s.Sid == "KmsThroughSsm"
      ]) == {
      StringEquals = { "kms:CallerAccount" = ["123456789012"] }
      StringLike   = { "kms:ViaService" = ["ssm.*.amazonaws.com"] }
    }
    error_message = "KMS use on \"*\" must stay limited to SSM calls from this account."
  }

  assert {
    condition = one([
      for s in jsondecode(aws_iam_role_policy.deploy_access[0].policy).Statement : s.Condition if s.Sid == "TerraformStateList"
    ]) == { StringLike = { "s3:prefix" = ["projects/example/environments/prod/*"] } }
    error_message = "Listing the state bucket must be limited to the project's key prefix."
  }
}

run "state_kms_statement_is_optional" {
  command = plan

  variables {
    deploy_access = {
      ssm_parameter_prefixes = ["/example"]
      state_bucket_name      = "example-state"
      state_key_prefixes     = ["projects/example/environments/prod"]
    }
  }

  assert {
    condition     = !contains([for s in jsondecode(aws_iam_role_policy.deploy_access[0].policy).Statement : s.Sid], "TerraformStateKms")
    error_message = "No state KMS statement without a state KMS key."
  }
}

run "ssm_paths_are_validated" {
  command = plan

  variables {
    deploy_access = {
      ssm_parameter_prefixes = ["example/"]
      state_bucket_name      = "example-state"
      state_key_prefixes     = ["projects/example/environments/prod"]
    }
  }

  expect_failures = [var.deploy_access]
}

run "state_key_prefixes_are_validated" {
  command = plan

  variables {
    deploy_access = {
      ssm_parameter_prefixes = ["/example"]
      state_bucket_name      = "example-state"
      state_key_prefixes     = ["/projects/example/"]
    }
  }

  expect_failures = [var.deploy_access]
}

run "empty_ssm_prefix_list_is_rejected" {
  command = plan

  variables {
    deploy_access = {
      ssm_parameter_prefixes = []
      state_bucket_name      = "example-state"
      state_key_prefixes     = ["projects/example/environments/prod"]
    }
  }

  expect_failures = [var.deploy_access]
}

run "empty_state_key_prefix_list_is_rejected" {
  command = plan

  variables {
    deploy_access = {
      ssm_parameter_prefixes = ["/example"]
      state_bucket_name      = "example-state"
      state_key_prefixes     = []
    }
  }

  expect_failures = [var.deploy_access]
}
