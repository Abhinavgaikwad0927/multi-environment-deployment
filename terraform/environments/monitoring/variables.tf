variable "project_name" {
  type    = string
  default = "multi-environment-deployment"
}

variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_account_id" {
  type = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Provide a valid AWS account ID."
  }
}

variable "vpc_cidr" {
  type    = string
  default = "10.40.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.40.1.0/24"
}

variable "availability_zone" {
  type    = string
  default = "ap-south-1a"
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

variable "ami_id" {
  type    = string
  default = null
}

variable "root_volume_size" {
  type    = number
  default = 20
}


variable "active_environments" {
  description = "Application environments connected to monitoring"
  type        = set(string)
  default     = []

  validation {
    condition = alltrue([
      for env in var.active_environments :
      contains(["dev", "qa", "prod"], env)
    ])
    error_message = "Only dev, qa and prod are supported."
  }
}
