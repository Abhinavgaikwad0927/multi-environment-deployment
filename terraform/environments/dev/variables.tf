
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
  description = "DEV VPC CIDR"
  type        = string
  default     = "10.10.0.0/16"

  validation {
    condition     = var.vpc_cidr == "10.10.0.0/16"
    error_message = "DEV must use 10.10.0.0/16."
  }
}

variable "public_subnet_cidr" {
  description = "DEV public subnet CIDR"
  type        = string
  default     = "10.10.1.0/24"

  validation {
    condition     = can(cidrnetmask(var.public_subnet_cidr))
    error_message = "Provide a valid subnet CIDR."
  }
}

variable "availability_zone" {
  description = "DEV Availability Zone"
  type        = string
  default     = "ap-south-1a"
}

variable "instance_type" {
  description = "Application EC2 instance type"
  type        = string
  default     = "t3.micro"
  validation {
    condition = contains(
      ["t3.micro", "t3.small"],
      var.instance_type
    )

    error_message = "DEV and QA support t3.micro or t3.small."
  }
}

variable "ami_id" {
  description = "Optional pinned Ubuntui 24.04 AMD64 AMI"
  type        = string
  default     = null
  validation {
    condition = var.ami_id == null ? true : (
      can(regex("^ami-[0-9a-f]+$", var.ami_id))
    )

    error_message = "Provide a valid AMI ID or null for dynamic discovery."
  }
}

variable "key_name" {
  description = "Existing EC2 SSH key pair"
  type        = string
  default     = null
}

variable "enable_ssh" {
  description = "Enable restricted SSH access"
  type        = bool
  default     = false
}

variable "admin_cidr" {
  description = "Trusted administrator IPv4 address with /32"
  type        = string

  validation {
    condition = try(
      can(cidrnetmask(var.admin_cidr)) &&
      endswith(var.admin_cidr, "/32"),
      false
    )

    error_message = "Provide a trusted IPv4 address with a /32 prefix."
  }
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB"
  type        = number
  default     = 10
  validation {
    condition = (
      var.root_volume_size >= 8 &&
      var.root_volume_size <= 30 &&
      floor(var.root_volume_size) == var.root_volume_size
    )

    error_message = "Root volume must be an integer between 8 and 30 GiB."
  }
}

variable "ecr_repository_name" {
  description = "Shared ECR repository name"
  type        = string
  default     = "multi-environment-deployment-app"
}

variable "enable_detailed_monitoring" {
  description = "Enable detailed EC2 monitoring"
  type        = bool
  default     = false
}

