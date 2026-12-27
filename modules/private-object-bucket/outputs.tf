# PUBLIC REPOSITORY — Synthetic examples only. Never commit secrets, private identifiers, customer data, logs, plans or state.
output "bucket_name" {
  description = "Name of the private object bucket"
  value       = aws_s3_bucket.this.bucket
}

output "bucket_arn" {
  description = "ARN of the private object bucket"
  value       = aws_s3_bucket.this.arn
}
