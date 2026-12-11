
variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "multi-environment-deployment"
}

variable "owner" {
  description = "Infrastructure owner"
  type        = string
  default     = "Abhinav Gaikwad"
}

variable "repository_name" {
  description = "Shared ECR repository name"
  type        = string
  default     = "multi-environment-deployment-app"
}

variable "scan_on_push" {
  description = "Enable ECR image scanning"
  type        = bool
  default     = true
}

variable "untagged_image_retention_days" {
  description = "Retention period for untagged images"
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

