
output "state_bucket_name" {
  description = "Name of the Terraform remote state bucket"
  value       = aws_s3_bucket.terraform_state.id
}

output "state_bucket_arn" {
  description = "ARN of the Terraform state bucket"
  value       = aws_s3_bucket.terraform_state.arn
}

output "aws_region" {
  description = "AWS region used for bootstrap"
  value       = var.aws_region
}

output "state_locking" {
  description = "State locking strategy"
  value       = "Native S3 lockfile"
}

