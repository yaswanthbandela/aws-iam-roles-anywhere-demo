output "trust_anchor_arn" {
  value       = aws_rolesanywhere_trust_anchor.main.arn
  description = "The ARN of the AWS IAM Roles Anywhere Trust Anchor"
}

output "profile_arn" {
  value       = aws_rolesanywhere_profile.main.arn
  description = "The ARN of the AWS IAM Roles Anywhere Profile"
}

output "role_arn" {
  value       = aws_iam_role.workload_role.arn
  description = "The ARN of the IAM Role for external workloads to assume"
}

output "s3_bucket_name" {
  value       = aws_s3_bucket.demo_bucket.id
  description = "The name of the isolated S3 bucket"
}

output "aws_region" {
  value       = var.aws_region
  description = "The region where resources are deployed"
}
