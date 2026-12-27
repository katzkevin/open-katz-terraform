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

run "git_link_is_preserved_by_default" {
  command = plan
  assert {
    condition     = vercel_project.this.git_repository.repo == "example-owner/example" && vercel_project.this.git_repository.production_branch == "dev"
    error_message = "Existing callers must retain their GitHub repository and branch configuration."
  }
}

run "cli_only_project_has_no_git_link" {
  command = plan
  variables {
    connect_git_repository = false
  }
  assert {
    condition     = vercel_project.this.git_repository == null
    error_message = "CLI-only project creation must not ask Vercel to authorize a GitHub repository."
  }
}

run "node_runtime_can_be_pinned" {
  command = plan
  variables {
    node_version = "22.x"
  }
  assert {
    condition     = vercel_project.this.node_version == "22.x"
    error_message = "The Vercel runtime must use the caller's pinned Node version."
  }
}
