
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
      ["dev", "qa", "prod"],
      var.environment
    )

    error_message = "Environment must be dev, qa or prod."
  }
}

variable "ami_id" {
  description = "Optional custom AMI ID"
  type        = string
  default     = null
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.small"
}

variable "subnet_ids" {
  description = "Private subnets for Auto Scaling instances"
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "Provide at least two distinct subnet IDs."
  }
}

variable "security_group_ids" {
  description = "Security groups attached to EC2 instances"
  type        = list(string)

  validation {
    condition     = length(var.security_group_ids) > 0
    error_message = "At least one security group is required."
  }
}

variable "iam_instance_profile_name" {
  description = "IAM instance profile attached to EC2"
  type        = string

  validation {
    condition     = length(trimspace(var.iam_instance_profile_name)) > 0
    error_message = "An IAM instance profile is required."
  }
}

variable "target_group_arns" {
  description = "ALB target group ARNs"
  type        = list(string)

  validation {
    condition     = length(var.target_group_arns) > 0
    error_message = "At least one target group ARN is required."
  }
}

variable "key_name" {
  description = "Optional EC2 SSH key pair"
  type        = string
  default     = null
}

variable "min_size" {
  description = "Minimum number of EC2 instances"
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 0 && floor(var.min_size) == var.min_size
    error_message = "Minimum capacity must be a non-negative integer."
  }
}

variable "desired_capacity" {
  description = "Initial desired number of EC2 instances"
  type        = number
  default     = 2

  validation {
    condition     = var.desired_capacity >= 0 && floor(var.desired_capacity) == var.desired_capacity
    error_message = "Desired capacity must be a non-negative integer."
  }
}


variable "max_size" {
  description = "Maximum Auto Scaling Group capacity"
  type        = number
  default     = 4

  validation {
    condition = (
      var.max_size >= 0 &&
      floor(var.max_size) == var.max_size
    )

    error_message = "Maximum capacity must be a non-negative integer."
  }
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB"
  type        = number
  default     = 20

  validation {
    condition     = var.root_volume_size >= 8 && floor(var.root_volume_size) == var.root_volume_size
    error_message = "Root volume size must be an integer of at least 8 GiB."
  }
}

variable "root_volume_type" {
  description = "Root EBS volume type"
  type        = string
  default     = "gp3"

  validation {
    condition     = contains(["gp3", "gp2"], var.root_volume_type)
    error_message = "Root volume type must be gp3 or gp2."
  }
}

variable "kms_key_arn" {
  description = "Optional KMS key for EBS encryption"
  type        = string
  default     = null
}

variable "enable_detailed_monitoring" {
  description = "Enable detailed EC2 CloudWatch monitoring"
  type        = bool
  default     = false
}

variable "health_check_grace_period" {
  description = "Time allowed for instance initialization"
  type        = number
  default     = 300

  validation {
    condition     = var.health_check_grace_period >= 0 && floor(var.health_check_grace_period) == var.health_check_grace_period
    error_message = "Health check grace period must be a non-negative integer."
  }
}

variable "default_instance_warmup" {
  description = "Default instance warmup period in seconds"
  type        = number
  default     = 300

  validation {
    condition     = var.default_instance_warmup >= 0 && floor(var.default_instance_warmup) == var.default_instance_warmup
    error_message = "Instance warmup must be a non-negative integer."
  }
}

variable "enable_cpu_scaling" {
  description = "Enable CPU-based target tracking"
  type        = bool
  default     = true
}

variable "cpu_target_value" {
  description = "Target average CPU utilization percentage"
  type        = number
  default     = 60

  validation {
    condition     = var.cpu_target_value > 0 && var.cpu_target_value <= 100
    error_message = "CPU target must be greater than 0 and at most 100."
  }
}

variable "enable_instance_refresh" {
  description = "Enable rolling instance refresh"
  type        = bool
  default     = true
}

variable "min_healthy_percentage" {
  description = "Minimum healthy capacity during instance refresh"
  type        = number
  default     = 100

  validation {
    condition = (
      var.min_healthy_percentage >= 0 &&
      var.min_healthy_percentage <= 100 &&
      floor(var.min_healthy_percentage) == var.min_healthy_percentage
    )

    error_message = "Minimum healthy percentage must be an integer between 0 and 100."
  }
}

variable "max_healthy_percentage" {
  description = "Maximum capacity percentage during instance refresh"
  type        = number
  default     = 150

  validation {
    condition = (
      var.max_healthy_percentage >= 100 &&
      var.max_healthy_percentage <= 200 &&
      floor(var.max_healthy_percentage) == var.max_healthy_percentage
    )

    error_message = "Maximum healthy percentage must be an integer between 100 and 200."
  }
}

variable "user_data" {
  description = "Instance initialization script in plain text"
  type        = string

  validation {
    condition     = length(trimspace(var.user_data)) > 0
    error_message = "An instance initialization script is required."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

