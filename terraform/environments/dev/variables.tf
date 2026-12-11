
variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "multi-environment-deployment"
}

variable "owner" {
  description = "Infrastructure owner"
  type        = string
  default     = "Abhinav Gaikwad"
}

variable "vpc_cidr" {
  description = "DEV VPC CIDR"
  type        = string
  default     = "10.10.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "Provide a valid IPv4 CIDR."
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
  description = "DEV EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "Optional pinned Ubuntu AMI"
  type        = string
  default     = null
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

