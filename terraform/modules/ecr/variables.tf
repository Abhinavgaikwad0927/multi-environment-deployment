
variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "multi-environment-deployment"
}

variable "repository_name" {
  description = "Name of the private ECR repository"
  type        = string
  default     = "multi-environment-deployment-app"

  validation {
    condition = (
      length(var.repository_name) >= 2 &&
      length(var.repository_name) <= 256 &&
      can(regex(
        "^[a-z0-9]+([._-][a-z0-9]+)*(/[a-z0-9]+([._-][a-z0-9]+)*)*$",
        var.repository_name
      ))
    )

    error_message = "Provide a valid lowercase ECR repository name."
  }
}

variable "scan_on_push" {
  description = "Enable image vulnerability scanning on push"
  type        = bool
  default     = true
}

variable "encryption_type" {
  description = "ECR encryption type"
  type        = string
  default     = "AES256"

  validation {
    condition = contains(
      ["AES256", "KMS"],
      var.encryption_type
    )

    error_message = "Encryption type must be AES256 or KMS."
  }
}

variable "kms_key_arn" {
  description = "Optional customer-managed KMS key ARN"
  type        = string
  default     = null
}

variable "enable_lifecycle_policy" {
  description = "Enable automatic cleanup of untagged images"
  type        = bool
  default     = true
}

variable "untagged_image_retention_days" {
  description = "Number of days before untagged images expire"
  type        = number
  default     = 7

  validation {
    condition = (
      var.untagged_image_retention_days >= 1 &&
      floor(var.untagged_image_retention_days) ==
      var.untagged_image_retention_days
    )

    error_message = "Retention days must be a positive integer."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

