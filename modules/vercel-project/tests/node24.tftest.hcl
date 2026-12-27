# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
mock_provider "aws" {}
mock_provider "vercel" {}

variables {
  project_name           = "example-dev"
  production_branch      = "dev"
  github_repo            = "example-owner/example"
  vercel_team_id         = "synthetic-vercel-team-id"
  connect_git_repository = false
  node_version           = "24.x"
}

run "node24_cli_project" {
  command = plan
  assert {
    condition     = vercel_project.this.node_version == "24.x" && vercel_project.this.git_repository == null
    error_message = "The current provider must support Node 24 projects deployed through the CLI."
  }
}
