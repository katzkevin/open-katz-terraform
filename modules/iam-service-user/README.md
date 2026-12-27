> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# iam-service-user

Static-credential IAM user for contexts that cannot assume roles: cloud coding
agents (Codex Cloud), local Bedrock development, and similar. Creates the
policy (caller supplies the JSON), the user (optionally with that policy as a
permissions boundary), an access key, and optionally publishes the key pair to
SSM (`String` for the key ID, `SecureString` for the secret).

Prefer roles wherever the runtime supports them; this module exists for the
narrow set of consumers that genuinely need long-lived keys, and keeps those
keys scoped and centrally inventoried.

## Usage

```hcl
module "codex_user" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/iam-service-user?ref=v0.2.0"

  user_name   = "myproj-dev-codex-user"
  path        = "/myproj/dev/"
  policy_name = "myproj-dev-codex-user-permissions-boundary"
  policy_path = "/myproj/dev/"
  policy_json = jsonencode(local.codex_user_policy)

  user_tags = { Purpose = "Codex Cloud dev bootstrap and runtime" }

  access_key_id_ssm_parameter = {
    name        = "/myproj/dev/codex_aws_access_key_id"
    description = "AWS access key ID for Codex Cloud dev"
  }
  secret_access_key_ssm_parameter = {
    name        = "/myproj/dev/codex_aws_secret_access_key"
    description = "AWS secret access key for Codex Cloud dev"
  }
}
```

For a plain local-dev user without a permissions boundary or SSM publishing
(e.g. Bedrock local credentials), set `use_as_permissions_boundary = false`
and leave the SSM parameter variables null; read the key from the
`access_key_id` / `secret_access_key` outputs.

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
