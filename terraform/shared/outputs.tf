
output "aws_region" {
  description = "AWS deployment region"
  value       = var.aws_region
}

output "ecr_repository_name" {
  description = "Shared ECR repository name"
  value       = module.ecr.repository_name
}

output "ecr_repository_arn" {
  description = "Shared ECR repository ARN"
  value       = module.ecr.repository_arn
}

output "ecr_repository_url" {
  description = "Shared ECR repository URL"
  value       = module.ecr.repository_url
}

output "ecr_registry_id" {
  description = "ECR registry account ID"
  value       = module.ecr.registry_id
}

output "ecr_registry_url" {
  description = "ECR authentication endpoint"
  value       = module.ecr.registry_url
}

output "ecr_image_tag_mutability" {
  description = "Image tag mutability configuration"
  value       = module.ecr.image_tag_mutability
}

output "ecr_scan_on_push_enabled" {
  description = "Image scanning configuration"
  value       = module.ecr.scan_on_push_enabled
}

output "ecr_encryption_type" {
  description = "Repository encryption type"
  value       = module.ecr.encryption_type
}

output "ecr_lifecycle_policy_enabled" {
  description = "Lifecycle policy status"
  value       = module.ecr.lifecycle_policy_enabled
}

output "registry_metadata" {
  description = "Shared container registry metadata"

  value = {
    schema_version = 1

    project_name = var.project_name
    aws_region   = var.aws_region

    repository_name = module.ecr.repository_name
    repository_arn  = module.ecr.repository_arn
    repository_url  = module.ecr.repository_url

    registry_id  = module.ecr.registry_id
    registry_url = module.ecr.registry_url

    image_tag_mutability = module.ecr.image_tag_mutability

    scan_on_push_enabled = module.ecr.scan_on_push_enabled
  }
}

