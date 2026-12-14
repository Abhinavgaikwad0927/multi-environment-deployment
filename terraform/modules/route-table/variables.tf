
variable "project_name" {
  description = "Project name"
  type        = string
  default     = "multi-environment-deployment"
}

variable "environment" {
  description = "Deployment environment"
  type        = string

  validation {
    condition     = contains(["dev", "qa", "prod", "monitoring"], var.environment)
    error_message = "Environment must be dev, qa, prod or monitoring."
  }
}

variable "vpc_id" {
  description = "VPC ID for route table creation"
  type        = string
}

variable "internet_gateway_id" {
  description = "Internet Gateway ID for public routes"
  type        = string
  default     = null
}

variable "public_subnet_ids" {
  description = "Map of public subnet names and IDs"
  type        = map(string)
  default     = {}
}

variable "private_subnet_ids" {
  description = "Map of private subnet names and IDs"
  type        = map(string)
  default     = {}
}

variable "enable_nat_routes" {
  description = "Enable default NAT routes for private subnets"
  type        = bool
  default     = false
}

variable "nat_gateway_ids" {
  description = "Map of private subnet names to NAT Gateway IDs"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

