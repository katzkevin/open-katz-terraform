> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# github-oidc-cicd-role

GitHub Actions deploy role via OIDC: optional account-level GitHub OIDC
provider, an IAM role whose trust policy is scoped to one repo and an explicit
list of refs, plus managed-policy attachments and an optional inline policy.

The project-specific deploy policy is **not** in this module — build the
`aws_iam_policy_document` next to the resources it grants access to and pass
`inline_policy_json` in. The shared part is the OIDC trust mechanics.

## Usage

```hcl
module "cicd_role" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/github-oidc-cicd-role?ref=v0.2.0"

  role_name    = "myproj-cicd-role"
  github_repo  = "example-owner/myproj"
  allowed_refs = ["ref:refs/heads/main", "ref:refs/heads/dev"]

  managed_policy_arns = ["arn:aws:iam::aws:policy/AdministratorAccess"]
  inline_policy_json  = data.aws_iam_policy_document.cicd.json
}
```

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
