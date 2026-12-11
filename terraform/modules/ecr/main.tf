
locals {
  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = "shared"
      ManagedBy   = "Terraform"
    }
  )
}

# Private ECR repository

resource "aws_ecr_repository" "this" {
  name = var.repository_name

  image_tag_mutability = "IMMUTABLE"

  force_delete = false

  image_scanning_configuration {
    scan_on_push = var.scan_on_push
  }

  encryption_configuration {
    encryption_type = var.encryption_type

    kms_key = (
      var.encryption_type == "KMS"
      ? var.kms_key_arn
      : null
    )
  }

  tags = merge(
    local.common_tags,
    {
      Name    = var.repository_name
      Purpose = "Shared Application Container Registry"
    }
  )

  lifecycle {
    prevent_destroy = true

    precondition {
      condition = (
        var.kms_key_arn == null ||
        var.encryption_type == "KMS"
      )

      error_message = "A KMS key requires KMS encryption."
    }
  }
}

# Untagged image lifecycle policy

resource "aws_ecr_lifecycle_policy" "this" {
  count = var.enable_lifecycle_policy ? 1 : 0

  repository = aws_ecr_repository.this.name

  policy = jsonencode({
    rules = [
      {
        rulePriority = 1

        description = "Expire untagged images older than ${var.untagged_image_retention_days} days"

        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = var.untagged_image_retention_days
        }

        action = {
          type = "expire"
        }
      }
    ]
  })
}

