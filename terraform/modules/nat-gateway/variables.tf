
variable "project_name" {
  description = "Project name"
  type        = string
  default     = "multi-environment-deployment"
}

variable "environment" {
  description = "Deployment environment"
  type        = string

  validation {
    condition = contains(
      ["dev", "qa", "prod"],
      var.environment
    )

    error_message = "Environment must be dev, qa or prod."
  }
}

variable "public_subnet_ids" {
  description = "Map of public subnet names to IDs"
  type        = map(string)
}

variable "nat_gateway_mode" {
  description = "NAT deployment mode"
  type        = string
  default     = "single"

  validation {
    condition = contains(
      ["disabled", "single", "per_az"],
      var.nat_gateway_mode
    )

    error_message = "NAT mode must be disabled, single or per_az."
  }
}

variable "single_nat_subnet_key" {
  description = "Public subnet used in single NAT mode"
  type        = string
  default     = "public-1"
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

