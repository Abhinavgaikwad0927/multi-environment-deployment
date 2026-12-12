
data "aws_caller_identity" "current" {}

data "aws_partition" "current" {}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  ecr_repository_arn = join(":", [
    "arn",
    data.aws_partition.current.partition,
    "ecr",
    var.aws_region,
    data.aws_caller_identity.current.account_id,
    "repository/${var.ecr_repository_name}"
  ])
}

resource "terraform_data" "configuration_validation" {
  input = local.environment

  lifecycle {
    precondition {
      condition = alltrue([
        for az in var.availability_zones :
        contains(data.aws_availability_zones.available.names, az)
      ])

      error_message = "Selected Availability Zones must be available."
    }

    precondition {
      condition = (
        can(cidrnetmask(var.vpc_cidr)) &&
        endswith(var.vpc_cidr, "/16")
      )

      error_message = "Production VPC must use a valid IPv4 /16 CIDR."
    }

    precondition {
      condition = (
        var.min_size >= 2 &&
        var.desired_capacity >= var.min_size &&
        var.max_size >= var.desired_capacity
      )

      error_message = "Invalid production capacity configuration."
    }

    precondition {
      condition = var.enable_https ? (
        var.certificate_arn != null &&
        var.certificate_arn != ""
      ) : true

      error_message = "HTTPS requires an ACM certificate."
    }

    precondition {
      condition     = !var.enable_production_capacity
      error_message = "Production capacity is blocked until release provisioning and live bootstrap validation are completed."
    }
  }
}

