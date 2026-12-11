
locals {
  instance_name = "${var.project_name}-${var.environment}-${var.name}"

  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

resource "aws_instance" "this" {
  ami           = local.selected_ami_id
  instance_type = var.instance_type

  subnet_id              = var.subnet_id
  vpc_security_group_ids = var.security_group_ids

  associate_public_ip_address = (
    var.associate_public_ip_address
  )

  key_name             = var.key_name
  iam_instance_profile = var.iam_instance_profile

  monitoring = var.enable_detailed_monitoring

  disable_api_termination = (
    var.enable_termination_protection
  )

  user_data                   = var.user_data
  user_data_replace_on_change = var.user_data_replace_on_change

  # Enforce IMDSv2

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  # Encrypted root storage

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    encrypted             = true
    kms_key_id            = var.kms_key_id
    delete_on_termination = true

    tags = merge(
      local.common_tags,
      {
        Name = "${local.instance_name}-root"
      }
    )
  }

  tags = merge(
    local.common_tags,
    {
      Name = local.instance_name
      Role = var.name
    }
  )

  lifecycle {
    precondition {
      condition = (
        var.environment != "prod" ||
        !var.associate_public_ip_address
      )

      error_message = "Production EC2 instances must not have public IPv4 addresses."
    }
  }
}

