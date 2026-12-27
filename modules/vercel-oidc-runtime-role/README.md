> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# vercel-oidc-runtime-role

Creates a Vercel team-scoped OIDC provider and an IAM role for one Vercel
project. The trust policy accepts only the configured audience and explicit
Vercel environments. The caller supplies the project-specific permissions.

```hcl
module "vercel_runtime" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/vercel-oidc-runtime-role?ref=v0.8.2"

  role_name            = "example-dev-vercel-runtime"
  vercel_team_slug     = "example-team"
  vercel_project_name  = "example-dev"
  allowed_environments = ["production"]
  audience             = "sts.amazonaws.com"

  inline_policy_json = data.aws_iam_policy_document.runtime.json
}
```

Enable OIDC on the Vercel project. For Vercel Terraform provider 1.x:

```hcl
oidc_token_config = {
  enabled = true
}
```

The project must use team issuer mode. Install a release of
`@vercel/oidc-aws-credentials-provider` that supports custom-audience exchange,
then request the exact audience registered here:

```ts
awsCredentialsProvider({
  roleArn,
  audience: 'sts.amazonaws.com',
});
```

Vercel names its tokens with this subject shape:

```text
owner:<team-slug>:project:<project-name>:environment:<environment>
```

The module uses exact `StringEquals` conditions for the audience and each
allowed subject. Team or project renames require a reviewed trust-policy
update before the renamed deployment can assume the role.

## Provider ownership

AWS permits one OIDC provider for each issuer URL in an account. Exactly one
Terraform root per AWS account and Vercel team should use
`create_oidc_provider = true`. Other roles set it to `false` and pass the
existing `oidc_provider_arn`. A reused provider must already register the exact
required `audience`; use the provider's existing legacy team audience until a
separate change adds `sts.amazonaws.com` to its client IDs.

## Permissions

Keep resource permissions in the consumer so the policy can name exact
project-owned resources. Use `inline_policy_json` for a least-privilege policy;
do not attach a broad managed policy when exact resource ARNs are available.

## Requirements

Terraform `>= 1.13` and `hashicorp/aws >= 6.0`.
