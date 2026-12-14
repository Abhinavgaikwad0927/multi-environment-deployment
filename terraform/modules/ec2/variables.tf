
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

variable "name" {
  description = "Logical name of the EC2 instance"
  type        = string
  default     = "application"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "Optional custom AMI ID"
  type        = string
  default     = null

  validation {
    condition = var.ami_id == null ? true : can(
      regex("^ami-[0-9a-f]+$", var.ami_id)
    )

    error_message = "Provide a valid AMI ID."
  }
}

variable "subnet_id" {
  description = "Subnet ID for EC2 deployment"
  type        = string
}

variable "security_group_ids" {
  description = "Security group IDs attached to EC2"
  type        = list(string)

  validation {
    condition     = length(var.security_group_ids) > 0
    error_message = "At least one security group is required."
  }
}

variable "associate_public_ip_address" {
  description = "Assign a public IPv4 address"
  type        = bool
  default     = false
}

variable "key_name" {
  description = "Existing AWS EC2 key pair name"
  type        = string
  default     = null
}

variable "iam_instance_profile" {
  description = "IAM instance profile name"
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB"
  type        = number
  default     = 10

  validation {
    condition = (
      var.root_volume_size >= 8 &&
      var.root_volume_size <= 100 &&
      floor(var.root_volume_size) == var.root_volume_size
    )

    error_message = "Root volume size must be an integer between 8 and 100 GiB."
  }
}

variable "kms_key_id" {
  description = "Optional KMS key ARN for EBS encryption"
  type        = string
  default     = null
}

variable "enable_detailed_monitoring" {
  description = "Enable EC2 detailed CloudWatch monitoring"
  type        = bool
  default     = false
}

variable "enable_termination_protection" {
  description = "Enable EC2 API termination protection"
  type        = bool
  default     = false
}

variable "user_data" {
  description = "Optional EC2 initialization script"
  type        = string
  default     = null
}

variable "user_data_replace_on_change" {
  description = "Replace EC2 when user data changes"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

