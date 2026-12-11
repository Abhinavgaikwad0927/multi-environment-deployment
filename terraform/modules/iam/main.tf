
locals {
  role_name = "${var.project_name}-${var.environment}-${var.name}-role"

  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

# EC2 IAM role

resource "aws_iam_role" "ec2" {
  name        = local.role_name
  description = "EC2 application role for ${var.environment}"

  assume_role_policy = (
    data.aws_iam_policy_document.ec2_assume_role.json
  )

  permissions_boundary = var.permissions_boundary_arn

  tags = merge(
    local.common_tags,
    {
      Name = local.role_name
    }
  )

  lifecycle {
    precondition {
      condition     = length(local.role_name) <= 64
      error_message = "IAM role name must not exceed 64 characters."
    }
  }
}

# Custom ECR pull policy

resource "aws_iam_policy" "ecr_pull" {
  count = length(var.ecr_repository_arns) > 0 ? 1 : 0

  name = "${var.project_name}-${var.environment}-${var.name}-ecr-pull"

  description = "Repository-specific ECR pull permissions"

  policy = data.aws_iam_policy_document.ecr_pull[0].json

  tags = local.common_tags
}

# Attach ECR policy to EC2 role

resource "aws_iam_role_policy_attachment" "ecr_pull" {
  count = length(var.ecr_repository_arns) > 0 ? 1 : 0

  role       = aws_iam_role.ec2.name
  policy_arn = aws_iam_policy.ecr_pull[0].arn
}

# Optional Systems Manager permissions

resource "aws_iam_role_policy_attachment" "ssm" {
  count = var.enable_ssm ? 1 : 0

  role = aws_iam_role.ec2.name

  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Optional CloudWatch agent permissions

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  count = var.enable_cloudwatch ? 1 : 0

  role = aws_iam_role.ec2.name

  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# EC2 instance profile

resource "aws_iam_instance_profile" "ec2" {
  name = "${var.project_name}-${var.environment}-${var.name}-profile"

  role = aws_iam_role.ec2.name

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-${var.environment}-${var.name}-profile"
    }
  )

  depends_on = [
    aws_iam_role_policy_attachment.ecr_pull,
    aws_iam_role_policy_attachment.ssm,
    aws_iam_role_policy_attachment.cloudwatch
  ]
}

