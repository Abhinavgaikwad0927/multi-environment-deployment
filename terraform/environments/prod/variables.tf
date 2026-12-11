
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
  description = "Production VPC CIDR"
  type        = string
  default     = "10.30.0.0/16"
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
}

variable "ami_id" {
  description = "Optional pinned Ubuntu AMI"
  type        = string
  default     = null
}

variable "root_volume_size" {
  description = "Root EBS volume size in GiB"
  type        = number
  default     = 20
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

