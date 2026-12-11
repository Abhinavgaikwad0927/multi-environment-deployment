
variable "aws_region" {
  description = "AWS region for bootstrap infrastructure"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Name of the DevOps project"
  type        = string
  default     = "multi-environment-deployment"
}

variable "owner" {
  description = "Owner of the infrastructure"
  type        = string
  default     = "Abhinav Gaikwad"
}

