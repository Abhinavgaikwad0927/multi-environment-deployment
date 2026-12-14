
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
  description = "ID of the VPC in which subnets will be created"
  type        = string
}

variable "subnets" {
  description = "Map of subnet configurations"

  type = map(object({
    cidr_block              = string
    availability_zone       = string
    subnet_type             = string
    map_public_ip_on_launch = optional(bool, false)
  }))

  validation {
    condition = length(var.subnets) > 0

    error_message = "At least one subnet must be configured."
  }

  validation {
    condition = alltrue([
      for subnet in values(var.subnets) :
      can(cidrnetmask(subnet.cidr_block))
    ])

    error_message = "Every subnet must have a valid IPv4 CIDR block."
  }

  validation {
    condition = alltrue([
      for subnet in values(var.subnets) :
      contains(["public", "private"], subnet.subnet_type)
    ])

    error_message = "Subnet type must be public or private."
  }

  validation {
    condition = alltrue([
      for subnet in values(var.subnets) :
      subnet.subnet_type != "private" ||
      !subnet.map_public_ip_on_launch
    ])

    error_message = "Private subnets must not automatically assign public IP addresses."
  }

  validation {
    condition = length(distinct([
      for subnet in values(var.subnets) :
      subnet.cidr_block
    ])) == length(var.subnets)

    error_message = "Subnet CIDR blocks must not be duplicated."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

