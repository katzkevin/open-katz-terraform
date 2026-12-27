# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
terraform {
  required_version = ">= 1.13"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0"
    }
    vercel = {
      # Tested with 3.17 and 4.8; Node 24 requires a 4.x provider.
      source  = "vercel/vercel"
      version = ">= 3.0, < 5.0"
    }
  }
}

resource "vercel_project" "this" {
  name           = var.project_name
  team_id        = var.vercel_team_id
  framework      = var.framework
  git_lfs        = var.git_lfs
  root_directory = var.root_directory
  node_version   = var.node_version

  git_repository = var.connect_git_repository ? {
    type              = "github"
    repo              = var.github_repo
    production_branch = var.production_branch
  } : null

  git_comments = var.git_comments

  ignore_command = var.ignore_command

  vercel_authentication = {
    deployment_type = var.vercel_authentication_deployment_type
  }

  # Pass null (not false) when disabled: the Vercel API/provider errors with
  # `not_found - The specified automation bypass does not exist` if you send
  # `false` to a project that never had a bypass. null leaves it unmanaged,
  # which is the intended "no bypass" state. (`terraform plan` can't catch this
  # — the error only surfaces at apply, when the provider calls the API.)
  protection_bypass_for_automation = var.protection_bypass_for_automation ? true : null

  # null leaves the project's existing setting unmanaged, so callers that do
  # not set this input see no plan change.
  automatically_expose_system_environment_variables = var.automatically_expose_system_environment_variables

  lifecycle {
    # The repo link is established once; re-linking on every apply churns.
    ignore_changes = [git_repository]
  }
}

resource "vercel_project_domain" "custom" {
  for_each = var.custom_domains

  project_id = vercel_project.this.id
  team_id    = var.vercel_team_id
  domain     = each.value
}

resource "vercel_project_environment_variable" "this" {
  for_each   = var.sensitive_env_vars
  project_id = vercel_project.this.id
  team_id    = var.vercel_team_id
  target     = var.env_var_targets
  key        = each.key
  value      = each.value
  sensitive  = true
}

resource "vercel_project_environment_variable" "non_sensitive" {
  for_each   = var.non_sensitive_env_vars
  project_id = vercel_project.this.id
  team_id    = var.vercel_team_id
  target     = var.env_var_targets
  key        = each.key
  value      = each.value
  sensitive  = false
}

# Vercel mints the project ID at create time, so CI cannot know it from git.
# Echo it to SSM at a caller-chosen path; the deploy job already holds AWS
# credentials through OIDC and reads it back from there. This is the supported
# handoff — see the module README for why it is not a GitHub Actions variable.
resource "aws_ssm_parameter" "vercel_project_id" {
  count = var.project_id_ssm_parameter_name != null ? 1 : 0

  name        = var.project_id_ssm_parameter_name
  type        = "String"
  value       = vercel_project.this.id
  description = coalesce(var.project_id_ssm_parameter_description, "Vercel project ID for ${var.project_name} (managed by terraform)")
}
