> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# github-oidc-cicd-role

GitHub Actions deploy role via OIDC: optional account-level GitHub OIDC
provider, an IAM role whose trust policy is scoped to one repo and an explicit
list of refs, plus managed-policy attachments and an optional inline policy.

The project-specific deploy policy is **not** in this module — build the
`aws_iam_policy_document` next to the resources it grants access to and pass
`inline_policy_json` in. The shared parts are the OIDC trust mechanics and,
through `deploy_access`, the permissions every Terraform-and-deploy role needs.

## Usage

```hcl
module "cicd_role" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/github-oidc-cicd-role?ref=v0.9.0"

  role_name    = "myproj-cicd-role"
  github_repo  = "example-owner/myproj"
  allowed_refs = ["ref:refs/heads/main", "ref:refs/heads/dev"]

  managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
  inline_policy_json  = data.aws_iam_policy_document.cicd.json
}
```

## Base deploy permissions

Set `deploy_access` for a role that runs `terraform apply` and deploys. It adds
a second inline policy, `<role_name>-deploy-access`, granting read and write on
the project's SSM parameters, read on named shared parameters, KMS use through
SSM, and the project's Terraform state. `inline_policy_json` then holds only
what is specific to the project.

```hcl
module "cicd_role" {
  # ...
  deploy_access = {
    ssm_parameter_prefixes = ["/myproj"]
    shared_ssm_parameters  = ["/example/shared/vercel_api_token"]
    state_bucket_name      = "terraform-state-123456789012"
    state_key_prefixes     = ["projects/myproj/environments/prod"]
    state_kms_key_arn      = "arn:aws:kms:us-east-2:123456789012:key/..."
  }
}
```

Keep the role in a root the role cannot apply, and leave that root's state
prefix out of `state_key_prefixes`, so a workflow cannot widen its own access.
State locking through DynamoDB is not covered; add it in `inline_policy_json`.

## Notes

- One GitHub OIDC provider per AWS account. Exactly one Terraform root should
  set `create_oidc_provider = true`; others pass `oidc_provider_arn`.
- The provider's thumbprint list is intentionally empty — AWS validates
  GitHub's TLS chain via trusted root CAs; pinned thumbprints drift when
  GitHub rotates certificates.
- Migrating from a layout with an unconditional provider and a single admin
  attachment, add to the calling root:

```hcl
moved {
  from = module.cicd_role.aws_iam_openid_connect_provider.github
  to   = module.cicd_role.aws_iam_openid_connect_provider.github[0]
}
moved {
  from = module.cicd_role.aws_iam_role_policy_attachment.cicd_admin
  to   = module.cicd_role.aws_iam_role_policy_attachment.managed["arn:aws:iam::aws:policy/AdministratorAccess"]
}
moved {
  from = module.cicd_role.aws_iam_role_policy.cicd
  to   = module.cicd_role.aws_iam_role_policy.inline[0]
}
```
