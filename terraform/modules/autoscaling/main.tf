
locals {
  resource_prefix = "${var.project_name}-${var.environment}"

  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

# Discover official Ubuntu 24.04 LTS AMI

data "aws_ami" "ubuntu" {
  count = var.ami_id == null ? 1 : 0

  most_recent = true

  owners = ["099720109477"]

  filter {
    name = "name"

    values = [
      "ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"
    ]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}

# Resolve selected AMI

locals {
  selected_ami_id = (
    var.ami_id != null
    ? var.ami_id
    : data.aws_ami.ubuntu[0].id
  )
}

# EC2 Launch Template

resource "aws_launch_template" "this" {
  name_prefix = "${local.resource_prefix}-lt-"

  description = "Launch template for ${var.environment} application instances"

  image_id      = local.selected_ami_id
  instance_type = var.instance_type
  key_name      = var.key_name

  update_default_version = true

  iam_instance_profile {
    name = var.iam_instance_profile_name
  }

  network_interfaces {
    associate_public_ip_address = false
    delete_on_termination       = true

    security_groups = var.security_group_ids
  }

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = var.root_volume_size
      volume_type           = var.root_volume_type
      encrypted             = true
      kms_key_id            = var.kms_key_arn
      delete_on_termination = true
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  monitoring {
    enabled = var.enable_detailed_monitoring
  }

  user_data = base64encode(var.user_data)

  tag_specifications {
    resource_type = "instance"

    tags = merge(
      local.common_tags,
      {
        Name = "${local.resource_prefix}-app"
      }
    )
  }

  tag_specifications {
    resource_type = "volume"

    tags = merge(
      local.common_tags,
      {
        Name = "${local.resource_prefix}-root-volume"
      }
    )
  }

  tag_specifications {
    resource_type = "network-interface"

    tags = merge(
      local.common_tags,
      {
        Name = "${local.resource_prefix}-eni"
      }
    )
  }

  tags = merge(
    local.common_tags,
    {
      Name = "${local.resource_prefix}-launch-template"
    }
  )
}

# Auto Scaling Group

resource "aws_autoscaling_group" "this" {
  name = "${local.resource_prefix}-asg"

  min_size         = var.min_size
  desired_capacity = var.desired_capacity
  max_size         = var.max_size

  vpc_zone_identifier = var.subnet_ids

  target_group_arns = var.target_group_arns

  health_check_type         = "ELB"
  health_check_grace_period = var.health_check_grace_period

  default_instance_warmup = var.default_instance_warmup

  capacity_rebalance = false

  force_delete = false

  launch_template {
    id = aws_launch_template.this.id

    version = tostring(
      aws_launch_template.this.latest_version
    )
  }

  dynamic "instance_refresh" {
    for_each = var.enable_instance_refresh ? [1] : []

    content {
      strategy = "Rolling"

      preferences {
        min_healthy_percentage = var.min_healthy_percentage
        max_healthy_percentage = var.max_healthy_percentage

        instance_warmup = var.default_instance_warmup

        skip_matching = true
        auto_rollback = true
      }
    }
  }

  enabled_metrics = [
    "GroupMinSize",
    "GroupMaxSize",
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupPendingInstances",
    "GroupTerminatingInstances",
    "GroupTotalInstances"
  ]

  metrics_granularity = "1Minute"

  dynamic "tag" {
    for_each = merge(
      local.common_tags,
      {
        Name = "${local.resource_prefix}-app"
      }
    )

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    ignore_changes = [
      desired_capacity
    ]

    precondition {
      condition = (
        var.min_size <= var.desired_capacity &&
        var.desired_capacity <= var.max_size
      )

      error_message = "Capacity must satisfy min_size <= desired_capacity <= max_size."
    }

    precondition {
      condition = (
        var.max_healthy_percentage -
        var.min_healthy_percentage <= 100
      )

      error_message = "The difference between maximum and minimum healthy percentages cannot exceed 100."
    }
  }
}

# CPU target tracking scaling policy

resource "aws_autoscaling_policy" "cpu" {
  count = var.enable_cpu_scaling ? 1 : 0

  name = "${local.resource_prefix}-cpu-target-tracking"

  autoscaling_group_name = aws_autoscaling_group.this.name

  policy_type = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = var.cpu_target_value

    disable_scale_in = false
  }
}

