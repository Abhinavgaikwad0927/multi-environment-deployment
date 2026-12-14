
variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "multi-environment-deployment"
}

variable "environment" {
  description = "Deployment environment"
  type        = string

  validation {
    condition = contains(
      ["dev", "qa", "prod", "monitoring"],
      var.environment
    )

    error_message = "Environment must be dev, qa, prod or monitoring."
  }
}

variable "name" {
  description = "Logical name of the IAM role"
  type        = string
  default     = "application"

  validation {
    condition = can(
      regex("^[a-zA-Z0-9-]+$", var.name)
    )

    error_message = "Name must contain only letters, numbers and hyphens."
  }
}

variable "ecr_repository_arns" {
  description = "ECR repositories from which EC2 can pull images"
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for arn in var.ecr_repository_arns :
      can(regex(
        "^arn:aws:ecr:[a-z0-9-]+:[0-9]{12}:repository/[a-z0-9._/-]+$",
        arn
      ))
    ])

    error_message = "Provide valid ECR repository ARNs without wildcard characters."
  }
}

variable "enable_ssm" {
  description = "Enable AWS Systems Manager permissions"
  type        = bool
  default     = true
}

variable "enable_cloudwatch" {
  description = "Enable CloudWatch agent permissions"
  type        = bool
  default     = false
}

variable "permissions_boundary_arn" {
  description = "Optional IAM permissions boundary ARN"
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

