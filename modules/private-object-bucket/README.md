> [!CAUTION]
> **PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.**

# private-object-bucket

Private S3 object storage with a deliberately fixed security and durability
posture:

- all four public-access controls enabled;
- bucket-owner-enforced ownership (ACLs disabled);
- explicit S3-managed encryption at rest;
- versioning enabled;
- a bucket policy denying non-TLS requests; and
- `force_destroy = false` so Terraform cannot empty the bucket during destroy.

The module manages the bucket boundary only. Consumers grant workload access
through their own least-privilege identity policies.

## Usage

```hcl
module "private_sources" {
  source = "git::https://github.com/katzkevin/open-katz-terraform.git//modules/private-object-bucket?ref=v0.8.2"

  bucket_name = "example-dev-123456789012-private-sources"
  tags = {
    Environment = "dev"
    Purpose     = "Private source originals"
  }
}
```

Only the bucket name and ARN are exposed. Object-level permissions remain at
the caller so a runtime can receive exactly the operations it uses.
