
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
      condition = contains(
        data.aws_availability_zones.available.names,
        var.availability_zone
      )

      error_message = "Selected Availability Zone is unavailable."
    }

    precondition {
      condition     = !var.enable_ssh || var.key_name != null
      error_message = "An EC2 key pair is required when SSH is enabled."
    }
  }
}

