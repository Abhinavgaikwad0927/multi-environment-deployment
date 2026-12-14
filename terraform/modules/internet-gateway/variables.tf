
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

variable "vpc_id" {
  description = "ID of the VPC to attach the Internet Gateway"
  type        = string

  validation {
    condition     = can(regex("^vpc-[0-9a-f]+$", var.vpc_id))
    error_message = "Provide a valid AWS VPC ID."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

