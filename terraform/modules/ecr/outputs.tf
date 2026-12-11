
output "repository_name" {
  description = "Name of the ECR repository"
  value       = aws_ecr_repository.this.name
}

output "repository_arn" {
  description = "ARN of the ECR repository"
  value       = aws_ecr_repository.this.arn
}

output "repository_url" {
  description = "URL used for Docker image push and pull"
  value       = aws_ecr_repository.this.repository_url
}

output "registry_id" {
  description = "AWS ECR registry account ID"
  value       = aws_ecr_repository.this.registry_id
}

output "registry_url" {
  description = "ECR registry authentication endpoint"

  value = split(
    "/",
    aws_ecr_repository.this.repository_url
  )[0]
}

output "image_tag_mutability" {
  description = "Repository image tag mutability"
  value       = aws_ecr_repository.this.image_tag_mutability
}

output "scan_on_push_enabled" {
  description = "Configured repository scan-on-push setting"
  value       = var.scan_on_push
}

output "encryption_type" {
  description = "Repository encryption type"
  value       = var.encryption_type
}

output "lifecycle_policy_enabled" {
  description = "Whether image lifecycle cleanup is enabled"
  value       = var.enable_lifecycle_policy
}

