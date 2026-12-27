> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# vercel-project

Vercel project wired the way our repos deploy: GitHub-linked project whose
production deployments are driven by CI (not the Vercel Git integration),
custom domains, env vars sourced by the caller (typically from SSM), and the
project ID exposed as a Terraform output for direct CI configuration.

One module call per environment — dev and prod are separate Vercel projects,
each treated as "production" within Vercel.

## Usage

```hcl
data "aws_ssm_parameter" "auth_secret" {
  name            = "/myproj/dev/web/auth_secret"
  with_decryption = true
}

module "web" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/vercel-project?ref=v0.9.0"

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
}
```

## CI project-ID handoff

Vercel assigns the project ID at create time, so Terraform learns it and the
deploy job needs it. Set `project_id_ssm_parameter_name` and the module writes
the ID to that path; the deploy job reads it back:

```hcl
module "web" {
  # ...
  project_id_ssm_parameter_name = "/myproj/dev/web/vercel_project_id"
}
```

```yaml
- name: Fetch deploy configuration
  run: |
    VERCEL_PROJECT_ID=$(aws ssm get-parameter \
      --name /myproj/dev/web/vercel_project_id \
      --query 'Parameter.Value' --output text)
    echo "VERCEL_PROJECT_ID=$VERCEL_PROJECT_ID" >> "$GITHUB_ENV"
```

The job already assumes an AWS role through OIDC for the rest of its work, so
this needs no additional credential. Terraform is the only writer.

Do not write the ID into a GitHub Actions variable instead. GitHub has no OIDC
equivalent for this and its built-in `GITHUB_TOKEN` has no `variables`
permission scope, so Terraform would need a personal access token — which has
to be stored in SSM anyway, and which expires. Once such a resource is in
state, an expired token fails `terraform plan`, and a workflow that plans
before every deploy stops deploying entirely.

`project_id` remains exported for callers that consume it inside Terraform.

## Notes

- `sensitive_env_vars` values may carry Terraform sensitivity (SSM data source
  values); the map's keys must be plain so `for_each` can enumerate them. Do
  not wrap the whole map in `sensitive()`.
- `lifecycle.ignore_changes = [git_repository]` is built in: the repo link is
  established once and re-linking churns on every apply.
- `git_comments = null` leaves Vercel defaults alone. Set both nested values
  to `false` to suppress Vercel commit and pull-request comments while keeping
  GitHub deployment/status behavior unchanged.
- `automatically_expose_system_environment_variables = null` (the default)
  leaves the project setting unmanaged. Set `true` when runtime code reads
  Vercel system env vars such as `VERCEL_REGION`; Vercel does not inject them
  while the setting is off.
- When adopting `aws_ssm_parameter.vercel_project_id` from an inline
  `aws_ssm_parameter` without `count`, add this block to the calling root.

  ```hcl
  moved {
    from = module.web.aws_ssm_parameter.vercel_project_id
    to   = module.web.aws_ssm_parameter.vercel_project_id[0]
  }
  ```

## Providers

`hashicorp/aws >= 6.0`, `vercel/vercel >= 3.0, < 5.0`. Compatibility is
tested with Vercel 3.17.0 and 4.8.2; Node 24 requires 4.x. The consuming root
module owns the provider lockfile.

## CLI-only project creation

Set `connect_git_repository = false` when GitHub Actions uploads the checked-out
source through the Vercel CLI. Terraform then creates the project without a
GitHub link, so bootstrap does not require Vercel GitHub App access. The default
is `true` for compatibility. Existing links remain ignored by lifecycle; this
option does not unlink an existing project.

Set `node_version = "24.x"` to pin the Vercel runtime to the Node version used
by the application and CI. The default is null for compatibility.

Node 24 requires Vercel provider 4.x. The module also supports provider 3.x
for existing callers; test that compatibility with
`terraform test -filter=tests/vercel-project.tftest.hcl`. The separate
`tests/node24.tftest.hcl` exercises the 4.x Node 24 path.
