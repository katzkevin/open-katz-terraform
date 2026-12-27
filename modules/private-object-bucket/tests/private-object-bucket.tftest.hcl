# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
mock_provider "aws" {}

override_data {
  target = data.aws_partition.current
  values = {
    partition = "aws"
  }
}

run "security_and_durability_defaults" {
  command = plan

  variables {
    bucket_name = "example-dev-123456789012-private-sources"
  }

  assert {
    condition     = aws_s3_bucket.this.force_destroy == false
    error_message = "The private bucket must never use force_destroy."
  }

  assert {
    condition     = aws_s3_bucket_ownership_controls.this.rule[0].object_ownership == "BucketOwnerEnforced"
    error_message = "The private bucket must disable ACL ownership."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_acls && aws_s3_bucket_public_access_block.this.block_public_policy && aws_s3_bucket_public_access_block.this.ignore_public_acls && aws_s3_bucket_public_access_block.this.restrict_public_buckets
    error_message = "Every S3 public-access control must remain enabled."
  }

  assert {
    condition     = one(one(aws_s3_bucket_server_side_encryption_configuration.this.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256"
    error_message = "The private bucket must explicitly encrypt objects at rest."
  }

  assert {
    condition     = aws_s3_bucket_versioning.this.versioning_configuration[0].status == "Enabled"
    error_message = "The private bucket must keep versioning enabled."
  }

  assert {
    condition     = strcontains(aws_s3_bucket_policy.tls_only.policy, "aws:SecureTransport") && strcontains(aws_s3_bucket_policy.tls_only.policy, "false")
    error_message = "The private bucket policy must deny non-TLS requests."
  }
}
