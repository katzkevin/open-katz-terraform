> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# iam-service-user

Static-credential IAM user for contexts that cannot assume roles: cloud coding
agents (Codex Cloud), local Bedrock development, and similar. Creates the
policy (caller supplies the JSON), the user (optionally with that policy as a
permissions boundary), and an access key. The sensitive credential outputs can
be delivered directly to a consumer or published together as one SSM
`SecureString`.

Prefer roles wherever the runtime supports them; this module exists for the
narrow set of consumers that genuinely need long-lived keys, and keeps those
keys scoped and centrally inventoried.

## Pull-based delivery

Use `credentials_ssm_parameter` when the consumer must fetch credentials. The
parameter contains one encrypted JSON document, so the access key ID cannot
drift from the secret half of the same credential.

```hcl
module "codex_user" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/iam-service-user?ref=v0.8.2"

  user_name   = "myproj-dev-codex-user"
  path        = "/myproj/dev/"
  policy_name = "myproj-dev-codex-user-permissions-boundary"
  policy_path = "/myproj/dev/"
  policy_json = jsonencode(local.codex_user_policy)

  user_tags = { Purpose = "Codex Cloud dev bootstrap and runtime" }

  credentials_ssm_parameter = {
    name        = "/myproj/dev/codex_aws_credentials"
    description = "AWS credential bundle for Codex Cloud dev"
    key_id      = "alias/myproj-parameter-key" # optional
  }
}
```

The decrypted parameter value follows the AWS `credential_process` JSON shape:

```json
{
  "Version": 1,
  "AccessKeyId": "<access-key-id>",
  "SecretAccessKey": "<secret-access-key>"
}
```

The consumer should retrieve it with decryption and pass it directly to its
credential loader without logging it or writing it to an unprotected file.

## Direct delivery

Leave every SSM parameter input null when Terraform can write the two sensitive
outputs directly to the consumer's secret environment. For example, compose
this module with `vercel-project`:

```hcl
module "runtime_user" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/iam-service-user?ref=v0.8.2"

  user_name   = "myproj-dev-runtime"
  policy_json = jsonencode(local.runtime_policy)
}

module "web" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/vercel-project?ref=v0.8.2"

  # ...project inputs...
  sensitive_env_vars = {
    AWS_ACCESS_KEY_ID     = module.runtime_user.access_key_id
    AWS_SECRET_ACCESS_KEY = module.runtime_user.secret_access_key
  }
}
```

The destination resource must treat both values as secrets. Terraform state
also contains the credentials, so use an encrypted, access-controlled state
backend.

For a local-development user without a permissions boundary, set
`use_as_permissions_boundary = false` and consume the same sensitive outputs
through an approved local secret-delivery process.

## Legacy split parameters

The module retains `access_key_id_ssm_parameter`,
`secret_access_key_ssm_parameter`, and `credentials_ssm_parameters` so existing
callers can upgrade without a plan change. These interfaces are deprecated.

Migrate in stages: add the encrypted bundle while keeping the split parameters,
switch and verify the consumer, then remove the legacy inputs during the
authorized cleanup. Removing either legacy input schedules its managed SSM
parameter for destruction.

Set `access_key_status = "Inactive"` to disable the managed key while retaining
the IAM user, access key, policies, and any SSM parameters. The default is
`"Active"` for existing callers.

## Notes

- `aws_iam_policy` treats `path` and `description` as create-time attributes:
  changing them on an adopted policy forces replacement. Pass the existing
  values exactly when migrating.
- Typical migration moves, declared in the calling root:

```hcl
moved {
  from = aws_iam_user.codex_user
  to   = module.codex_user.aws_iam_user.this
}
moved {
  from = aws_iam_user_policy_attachment.codex_user
  to   = module.codex_user.aws_iam_user_policy_attachment.this[0]
}
```
