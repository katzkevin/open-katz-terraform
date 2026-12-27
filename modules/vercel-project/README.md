> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# vercel-project

Vercel project wired the way our repos deploy: GitHub-linked project whose
production deployments are driven by CI (not the Vercel Git integration),
custom domains, env vars sourced by the caller (typically from SSM), and the
project ID echoed back to SSM so CI can `vercel deploy` without GitHub vars.

One module call per environment — dev and prod are separate Vercel projects,
each treated as "production" within Vercel.

## Usage

```hcl
data "aws_ssm_parameter" "auth_secret" {
  name            = "/myproj/dev/web/auth_secret"
  with_decryption = true
}

module "web" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/vercel-project?ref=v0.1.1"

  project_name      = "myproj-dev"
  production_branch = "dev"
  github_repo       = "example-owner/myproj"
  vercel_team_id    = var.vercel_team_id
  root_directory    = "web"
  git_lfs           = true
  git_comments = {
    on_commit       = false
    on_pull_request = false
  }

  # Suppress Vercel Git-integration builds; CI deploys explicitly.
  ignore_command = "if [ \"$VERCEL_ENV\" = \"production\" ]; then exit 1; else exit 0; fi"

  custom_domains = ["myproj.dev.example.org"]

  sensitive_env_vars = {
    AUTH_SECRET = data.aws_ssm_parameter.auth_secret.value
  }
  non_sensitive_env_vars = {
    NEXT_PUBLIC_ENVIRONMENT = "dev"
  }

  project_id_ssm_parameter_name = "/myproj/dev/web/vercel_project_id"
}
```

## Notes

- `sensitive_env_vars` values may carry Terraform sensitivity (SSM data source
  values); the map's keys must be plain so `for_each` can enumerate them. Do
  not wrap the whole map in `sensitive()`.
- `lifecycle.ignore_changes = [git_repository]` is built in: the repo link is
  established once and re-linking churns on every apply.
- `git_comments = null` leaves Vercel defaults alone. Set both nested values
  to `false` to suppress Vercel commit and pull-request comments while keeping
  GitHub deployment/status behavior unchanged.
- Migrating from an inline `aws_ssm_parameter` without `count`, add this block to the calling root.

  ```hcl
  moved {
    from = module.web.aws_ssm_parameter.vercel_project_id
    to   = module.web.aws_ssm_parameter.vercel_project_id[0]
  }
  ```

## Providers

`hashicorp/aws >= 6.0`, `vercel/vercel >= 3.0, < 4.0` (4.x+ reworked the
project schema). The root module pins exact versions; repos still on vercel
provider 1.x must upgrade before adopting.
