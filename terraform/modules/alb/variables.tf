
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

variable "vpc_id" {
  description = "VPC ID for the target group"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets used by the Application Load Balancer"
  type        = list(string)

  validation {
    condition     = length(distinct(var.subnet_ids)) >= 2
    error_message = "Provide at least two distinct subnet IDs."
  }
}

variable "security_group_ids" {
  description = "Security groups attached to the ALB"
  type        = list(string)

  validation {
    condition     = length(var.security_group_ids) > 0
    error_message = "At least one security group is required."
  }
}

variable "internal" {
  description = "Create an internal load balancer"
  type        = bool
  default     = false
}

variable "target_port" {
  description = "Application port on target instances"
  type        = number
  default     = 8080

  validation {
    condition = (
      var.target_port >= 1 &&
      var.target_port <= 65535 &&
      floor(var.target_port) == var.target_port
    )

    error_message = "Target port must be an integer between 1 and 65535."
  }
}

variable "health_check_path" {
  description = "Application health check endpoint"
  type        = string
  default     = "/health"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "Health check path must start with /."
  }
}

variable "health_check_interval" {
  description = "Health check interval in seconds"
  type        = number
  default     = 30

  validation {
    condition = (
      var.health_check_interval >= 5 &&
      var.health_check_interval <= 300 &&
      floor(var.health_check_interval) == var.health_check_interval
    )

    error_message = "Health check interval must be an integer between 5 and 300 seconds."
  }
}

variable "health_check_timeout" {
  description = "Health check timeout in seconds"
  type        = number
  default     = 5

  validation {
    condition = (
      var.health_check_timeout >= 2 &&
      var.health_check_timeout <= 120 &&
      floor(var.health_check_timeout) == var.health_check_timeout
    )

    error_message = "Health check timeout must be an integer between 2 and 120 seconds."
  }
}

variable "healthy_threshold" {
  description = "Successful checks required for healthy status"
  type        = number
  default     = 2

  validation {
    condition = (
      var.healthy_threshold >= 2 &&
      var.healthy_threshold <= 10 &&
      floor(var.healthy_threshold) == var.healthy_threshold
    )

    error_message = "Healthy threshold must be an integer between 2 and 10."
  }
}

variable "unhealthy_threshold" {
  description = "Failed checks required for unhealthy status"
  type        = number
  default     = 3

  validation {
    condition = (
      var.unhealthy_threshold >= 2 &&
      var.unhealthy_threshold <= 10 &&
      floor(var.unhealthy_threshold) == var.unhealthy_threshold
    )

    error_message = "Unhealthy threshold must be an integer between 2 and 10."
  }
}

variable "health_check_matcher" {
  description = "Expected HTTP health check response codes"
  type        = string
  default     = "200"
}

variable "deregistration_delay" {
  description = "Target connection draining period in seconds"
  type        = number
  default     = 30

  validation {
    condition = (
      var.deregistration_delay >= 0 &&
      var.deregistration_delay <= 3600 &&
      floor(var.deregistration_delay) == var.deregistration_delay
    )

    error_message = "Deregistration delay must be an integer between 0 and 3600 seconds."
  }
}

variable "idle_timeout" {
  description = "ALB connection idle timeout in seconds"
  type        = number
  default     = 60

  validation {
    condition = (
      var.idle_timeout >= 1 &&
      var.idle_timeout <= 4000 &&
      floor(var.idle_timeout) == var.idle_timeout
    )

    error_message = "Idle timeout must be an integer between 1 and 4000 seconds."
  }
}

variable "enable_deletion_protection" {
  description = "Enable ALB deletion protection"
  type        = bool
  default     = false
}

variable "enable_https" {
  description = "Enable HTTPS listener and HTTP redirect"
  type        = bool
  default     = false
}

variable "certificate_arn" {
  description = "ACM certificate ARN for HTTPS"
  type        = string
  default     = null
}

variable "ssl_policy" {
  description = "TLS security policy for HTTPS listener"
  type        = string
  default     = "ELBSecurityPolicy-TLS13-1-2-2021-06"
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

