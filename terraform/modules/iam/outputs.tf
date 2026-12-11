
output "role_name" {
  description = "Name of the EC2 IAM role"
  value       = aws_iam_role.ec2.name
}

output "role_arn" {
  description = "ARN of the EC2 IAM role"
  value       = aws_iam_role.ec2.arn
}

output "role_unique_id" {
  description = "Unique ID of the IAM role"
  value       = aws_iam_role.ec2.unique_id
}

output "instance_profile_name" {
  description = "IAM instance profile name"
  value       = aws_iam_instance_profile.ec2.name
}

output "instance_profile_arn" {
  description = "IAM instance profile ARN"
  value       = aws_iam_instance_profile.ec2.arn
}

output "ecr_pull_policy_arn" {
  description = "ARN of the custom ECR pull policy"
  value       = try(aws_iam_policy.ecr_pull[0].arn, null)
}

output "ssm_enabled" {
  description = "Whether SSM permissions are enabled"
  value       = var.enable_ssm
}

output "cloudwatch_enabled" {
  description = "Whether CloudWatch agent permissions are enabled"
  value       = var.enable_cloudwatch
}

output "allowed_ecr_repository_arns" {
  description = "ECR repositories accessible by the role"
  value       = var.ecr_repository_arns
}

