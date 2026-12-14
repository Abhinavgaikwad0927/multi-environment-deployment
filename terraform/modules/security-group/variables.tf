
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
  description = "Logical name of the security group"
  type        = string

  validation {
    condition     = length(trimspace(var.name)) > 0
    error_message = "Security group name cannot be empty."
  }
}

variable "description" {
  description = "Purpose of the security group"
  type        = string
  default     = "Managed by Terraform"
}

variable "vpc_id" {
  description = "VPC ID for the security group"
  type        = string
}

variable "ingress_rules" {
  description = "Map of inbound security group rules"

  type = map(object({
    description                  = optional(string, "Managed by Terraform")
    ip_protocol                  = optional(string, "tcp")
    from_port                    = optional(number)
    to_port                      = optional(number)
    cidr_ipv4                    = optional(string)
    referenced_security_group_id = optional(string)
  }))

  default = {}

  validation {
    condition = alltrue([
      for rule in values(var.ingress_rules) :
      (rule.cidr_ipv4 != null) !=
      (rule.referenced_security_group_id != null)
    ])

    error_message = "Each ingress rule must specify exactly one source."
  }

  validation {
    condition = alltrue([
      for rule in values(var.ingress_rules) :
      rule.cidr_ipv4 == null ? true :
      can(cidrnetmask(rule.cidr_ipv4))
    ])

    error_message = "Ingress CIDR blocks must be valid IPv4 CIDRs."
  }

  validation {
    condition = alltrue([
      for rule in values(var.ingress_rules) :
      rule.ip_protocol == "-1" ?
      (rule.from_port == null && rule.to_port == null) :
      (
        contains(["tcp", "udp"], rule.ip_protocol) &&
        try(
          rule.from_port >= 0 &&
          rule.to_port <= 65535 &&
          rule.from_port <= rule.to_port,
          false
        )
      )
    ])

    error_message = "Use valid TCP or UDP port ranges, or protocol -1 without ports."
  }

  validation {
    condition = alltrue([
      for rule in values(var.ingress_rules) :
      rule.cidr_ipv4 == null ? true : try(
        cidrnetmask(rule.cidr_ipv4) != "0.0.0.0" ? true : (
          rule.ip_protocol == "tcp" &&
          rule.from_port == rule.to_port &&
          contains([80, 443], rule.from_port)
        ),
        false
      )
    ])

    error_message = "Unrestricted IPv4 ingress is permitted only for individual HTTP or HTTPS ports."
  }
}

variable "egress_rules" {
  description = "Map of outbound security group rules"

  type = map(object({
    description                  = optional(string, "Managed by Terraform")
    ip_protocol                  = optional(string, "tcp")
    from_port                    = optional(number)
    to_port                      = optional(number)
    cidr_ipv4                    = optional(string)
    referenced_security_group_id = optional(string)
  }))

  default = {}

  validation {
    condition = alltrue([
      for rule in values(var.egress_rules) :
      (rule.cidr_ipv4 != null) !=
      (rule.referenced_security_group_id != null)
    ])

    error_message = "Each egress rule must specify exactly one destination."
  }

  validation {
    condition = alltrue([
      for rule in values(var.egress_rules) :
      rule.cidr_ipv4 == null ? true :
      can(cidrnetmask(rule.cidr_ipv4))
    ])

    error_message = "Egress CIDR blocks must be valid IPv4 CIDRs."
  }

  validation {
    condition = alltrue([
      for rule in values(var.egress_rules) :
      rule.ip_protocol == "-1" ?
      (rule.from_port == null && rule.to_port == null) :
      (
        contains(["tcp", "udp"], rule.ip_protocol) &&
        try(
          rule.from_port >= 0 &&
          rule.to_port <= 65535 &&
          rule.from_port <= rule.to_port,
          false
        )
      )
    ])

    error_message = "Use valid TCP or UDP port ranges, or protocol -1 without ports."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}

