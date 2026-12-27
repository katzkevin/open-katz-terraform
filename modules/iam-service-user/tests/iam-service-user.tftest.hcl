# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
mock_provider "aws" {}

override_resource {
  target          = aws_iam_access_key.this
  override_during = plan
  values = {
    id     = "synthetic-access-key-id"
    secret = "synthetic-secret-access-key"
  }
}

run "encrypted_credential_bundle" {
  command = plan

  variables {
    user_name   = "example-bundle-user"
    policy_json = jsonencode({ Version = "2012-10-17", Statement = [] })
    credentials_ssm_parameter = {
      name        = "/example/dev/aws_credentials"
      description = "Synthetic credential bundle for module testing"
      key_id      = "alias/example-parameter-key"
      tags        = { Environment = "test" }
    }
  }

  assert {
    condition     = length(aws_ssm_parameter.credentials) == 1
    error_message = "The replacement credential-bundle input must create exactly one parameter."
  }

  assert {
    condition     = aws_ssm_parameter.credentials[0].type == "SecureString"
    error_message = "The credential bundle must always be encrypted as a SecureString."
  }

  assert {
    condition = nonsensitive(jsondecode(aws_ssm_parameter.credentials[0].value)) == {
      Version         = 1
      AccessKeyId     = "synthetic-access-key-id"
      SecretAccessKey = "synthetic-secret-access-key"
    }
    error_message = "The encrypted bundle must keep the access key ID and secret together in AWS credential_process JSON format."
  }

  assert {
    condition     = output.credentials_ssm_parameter_name == "/example/dev/aws_credentials"
    error_message = "The replacement output must expose the encrypted bundle's parameter name."
  }

  assert {
    condition     = length(aws_ssm_parameter.access_key_id) == 0 && length(aws_ssm_parameter.secret_access_key) == 0
    error_message = "Using the encrypted bundle must not implicitly create either deprecated split parameter."
  }
}

run "legacy_split_parameters_remain_compatible" {
  command = plan

  variables {
    user_name   = "example-legacy-user"
    policy_json = jsonencode({ Version = "2012-10-17", Statement = [] })
    access_key_id_ssm_parameter = {
      name = "/example/dev/legacy_access_key_id"
    }
    secret_access_key_ssm_parameter = {
      name = "/example/dev/legacy_secret_access_key"
    }
  }

  assert {
    condition     = length(aws_ssm_parameter.credentials) == 0
    error_message = "Existing callers must not receive the replacement bundle unless they opt in."
  }

  assert {
    condition     = aws_ssm_parameter.access_key_id[0].type == "String" && aws_ssm_parameter.secret_access_key[0].type == "SecureString"
    error_message = "The compatibility release must preserve the legacy split parameter types until consumers migrate."
  }

  assert {
    condition     = output.credentials_ssm_parameters.access_key_id == "/example/dev/legacy_access_key_id" && output.credentials_ssm_parameters.secret_access_key == "/example/dev/legacy_secret_access_key"
    error_message = "The deprecated legacy output must remain address- and shape-compatible."
  }
}

run "direct_delivery_creates_no_parameters" {
  command = plan

  variables {
    user_name   = "example-direct-user"
    policy_json = jsonencode({ Version = "2012-10-17", Statement = [] })
  }

  assert {
    condition     = length(aws_ssm_parameter.credentials) == 0 && length(aws_ssm_parameter.access_key_id) == 0 && length(aws_ssm_parameter.secret_access_key) == 0
    error_message = "Callers that deliver the sensitive outputs directly must not receive any SSM parameters."
  }
}
