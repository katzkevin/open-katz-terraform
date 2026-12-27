# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
mock_provider "aws" {}

mock_provider "vercel" {
  mock_resource "vercel_project" {
    override_during = plan
    defaults = {
      id = "synthetic-vercel-project-id"
    }
  }
}

variables {
  project_name      = "example-dev"
  production_branch = "dev"
  github_repo       = "example-owner/example"
  vercel_team_id    = "synthetic-vercel-team-id"
}

run "ssm_handoff_is_opt_in" {
  command = plan

  assert {
    condition     = output.project_id == "synthetic-vercel-project-id"
    error_message = "The project_id output must remain available to callers that consume it inside Terraform."
  }

  assert {
    condition     = length(aws_ssm_parameter.vercel_project_id) == 0 && output.ssm_project_id_path == null
    error_message = "The Vercel module must not create the SSM handoff unless the caller asks for it."
  }
}

run "ssm_handoff_publishes_the_project_id" {
  command = plan

  variables {
    project_id_ssm_parameter_name = "/example/dev/web/vercel_project_id"
  }

  assert {
    condition     = aws_ssm_parameter.vercel_project_id[0].type == "String"
    error_message = "The project ID is not a secret and must stay a plain String parameter."
  }

  assert {
    condition     = output.ssm_project_id_path == "/example/dev/web/vercel_project_id"
    error_message = "ssm_project_id_path must report the parameter the deploy job reads."
  }
}

run "system_env_exposure_can_be_enabled" {
  command = plan

  variables {
    automatically_expose_system_environment_variables = true
  }

  assert {
    condition     = vercel_project.this.automatically_expose_system_environment_variables == true
    error_message = "Callers must be able to expose VERCEL_REGION and the other system env vars."
  }
}
