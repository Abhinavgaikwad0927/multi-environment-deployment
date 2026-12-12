
variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "ap-south-1"
  validation {
    condition     = var.aws_region == "ap-south-1"
    error_message = "This project supports the ap-south-1 region."
  }
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "multi-environment-deployment"
  validation {
    condition = (
      length(var.project_name) >= 3 &&
      length(var.project_name) <= 32 &&
      can(regex("^[a-z][a-z0-9-]*$", var.project_name))
    )

    error_message = "Project name must contain 3-32 lowercase letters, numbers or hyphens."
  }

}

variable "owner" {
  description = "Infrastructure owner"
  type        = string
  default     = "Abhinav Gaikwad"
  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "Infrastructure owner cannot be empty."
  }
}

variable "vpc_cidr" {
  description = "Production VPC CIDR"
  type        = string
  default     = "10.30.0.0/16"
  validation {
    condition     = var.vpc_cidr == "10.30.0.0/16"
    error_message = "PROD must use 10.30.0.0/16."
  }
}

variable "availability_zones" {
  description = "Production Availability Zones"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]

  validation {
    condition = (
      length(var.availability_zones) == 2 &&
      length(distinct(var.availability_zones)) == 2
    )

    error_message = "Provide two distinct Availability Zones."
  }
}

variable "instance_type" {
  description = "Production EC2 instance type"
  type        = string
  default     = "t3.small"
  validation {
    condition = contains(
      ["t3.small", "t3.medium"],
      var.instance_type
    )

    error_message = "PROD supports t3.small or t3.medium."
  }
}

variable "ami_id" {
  description = "Optional pinned Ubuntu 24.04 AMD64 AMI"
  type        = string
  default     = null
  validation {
    condition = var.ami_id == null ? true : (
      can(regex("^ami-[0-9a-f]+$", var.ami_id))
    )

    error_message = "Provide a valid AMI ID or null for dynamic discovery."
  }
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB"
  type        = number
  default     = 20
  validation {
    condition = (
      var.root_volume_size >= 10 &&
      var.root_volume_size <= 50 &&
      floor(var.root_volume_size) == var.root_volume_size
    )

    error_message = "Production root volume must be an integer between 10 and 50 GiB."
  }
}

variable "ecr_repository_name" {
  description = "Shared ECR repository name"
  type        = string
  default     = "multi-environment-deployment-app"
}

variable "enable_production_capacity" {
  description = "Activate production instances after bootstrap readiness"
  type        = bool
  default     = false
}

variable "min_size" {
  description = "Target minimum production capacity"
  type        = number
  default     = 2
}

variable "desired_capacity" {
  description = "Target initial production capacity"
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Maximum production capacity"
  type        = number
  default     = 4
}

variable "cpu_target_value" {
  description = "Target average CPU utilization"
  type        = number
  default     = 60
}

variable "enable_cpu_scaling" {
  description = "Enable CPU target tracking"
  type        = bool
  default     = true
}

variable "enable_detailed_monitoring" {
  description = "Enable detailed EC2 monitoring"
  type        = bool
  default     = false
}

variable "enable_https" {
  description = "Enable HTTPS on the ALB"
  type        = bool
  default     = false
}

variable "certificate_arn" {
  description = "ACM certificate ARN"
  type        = string
  default     = null
}

variable "enable_alb_deletion_protection" {
  description = "Enable ALB deletion protection"
  type        = bool
  default     = false
}

variable "nat_gateway_mode" {
  description = "Production NAT Gateway deployment mode"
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
  description = "Public subnet hosting the single NAT Gateway"
  type        = string
  default     = "public-1"

  validation {
    condition = contains(
      ["public-1", "public-2"],
      var.single_nat_subnet_key
    )

    error_message = "Select public-1 or public-2."
  }
}

