> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# vercel-ssm-secrets

Sensitive Vercel environment variables whose values live only in SSM. For each
entry the module creates a `SecureString` parameter as a handle, reads its
value ephemerally at apply, and writes it to Vercel through the write-only
`value_wo` argument. The value never enters Terraform state.

Requires Vercel provider 4.8+. Callers on Vercel provider 3.x keep using
`sensitive_env_vars` on `vercel-project`.

Variables target `production` only. A caller whose `env_var_targets` includes
another target keeps `sensitive_env_vars`; moving such a variable here would
remove it from the other targets.

## Usage

```hcl
module "web_secrets" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/vercel-ssm-secrets?ref=v0.9.0"

  project_id     = module.web.project_id
  vercel_team_id = var.vercel_team_id

  secrets = {
    AUTH_SECRET = "/myproj/dev/web/auth_secret"
  }
}
```

## First apply

The first apply creates each handle holding a placeholder, then stops with an
error naming the parameter. Write the real value to that SecureString in AWS Systems Manager Parameter Store, then apply again. Keep secret values out of command arguments, logs and Terraform configuration.

## Rotation

Write the new value to SSM and apply. Each write raises the parameter version,
which the module carries in the Vercel variable's comment; that change is what
makes the provider send the new value. Redeploy for the app to pick it up.

## Notes

- The role that applies creates, reads, and refreshes the parameters.
  `deploy_access` on `github-oidc-cicd-role` grants what that needs when the
  parameter names sit under one of its `ssm_parameter_prefixes`.

## Adopting existing secrets

Add both `moved` blocks to the calling root, and delete the
`data "aws_ssm_parameter"` reads that fed `sensitive_env_vars`; while they
remain, the value is still in state. Without the first `moved` block, the plan
destroys the existing parameter and the secret with it.

```hcl
moved {
  from = aws_ssm_parameter.auth_secret
  to   = module.web_secrets.aws_ssm_parameter.handle["AUTH_SECRET"]
}
moved {
  from = module.web.vercel_project_environment_variable.this["AUTH_SECRET"]
  to   = module.web_secrets.vercel_project_environment_variable.secret["AUTH_SECRET"]
}
```

- Expected plan: no change to the parameter, and an in-place update to the
  Vercel variable (`value` removed, `comment` added).
- Move the parameter only if `terraform state show` reports
  `has_value_wo = true` for it. A parameter that was imported, or that used
  `value`, stores its decrypted value in state, and the module refuses it.
  For one of those, save the value, leave out its `moved` block so Terraform
  replaces the parameter (this can take two applies), then write the value
  back.
- A parameter Terraform never managed has no state to move. Save its value,
  delete the parameter by hand, let the module create it, then write the value
  back. Remove any `import` block for it; importing puts the value in state.
- The module checks only that a value is not the placeholder. Keep any shape
  or length checks in the app.
- The Vercel variable's old value stays in earlier state versions, so rotate
  the secret afterwards.
