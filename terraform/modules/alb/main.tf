
locals {
  resource_prefix = "${var.project_name}-${var.environment}"

  alb_name = "${substr(local.resource_prefix, 0, 19)}-${substr(sha1(local.resource_prefix), 0, 8)}-alb"

  target_group_name = "${substr(local.resource_prefix, 0, 19)}-${substr(sha1(local.resource_prefix), 0, 8)}-tg"

  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

# Application Load Balancer

resource "aws_lb" "this" {
  name               = local.alb_name
  internal           = var.internal
  load_balancer_type = "application"
  ip_address_type    = "ipv4"

  security_groups = var.security_group_ids
  subnets         = var.subnet_ids

  enable_deletion_protection = var.enable_deletion_protection

  idle_timeout = var.idle_timeout

  drop_invalid_header_fields = true

  desync_mitigation_mode = "defensive"

  enable_http2 = true

  tags = merge(
    local.common_tags,
    {
      Name = local.alb_name
    }
  )
}

# Application Target Group

resource "aws_lb_target_group" "this" {
  name        = local.target_group_name
  port        = var.target_port
  protocol    = "HTTP"
  target_type = "instance"

  vpc_id = var.vpc_id

  deregistration_delay = var.deregistration_delay

  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled = true

    protocol = "HTTP"
    port     = "traffic-port"
    path     = var.health_check_path

    interval = var.health_check_interval
    timeout  = var.health_check_timeout

    healthy_threshold   = var.healthy_threshold
    unhealthy_threshold = var.unhealthy_threshold

    matcher = var.health_check_matcher
  }

  tags = merge(
    local.common_tags,
    {
      Name = local.target_group_name
    }
  )

  lifecycle {
    precondition {
      condition = (
        var.health_check_timeout <
        var.health_check_interval
      )

      error_message = "Health check timeout must be shorter than the interval."
    }
  }
}

# HTTP listener

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn

  port     = 80
  protocol = "HTTP"

  default_action {
    type = var.enable_https ? "redirect" : "forward"

    target_group_arn = (
      var.enable_https
      ? null
      : aws_lb_target_group.this.arn
    )

    dynamic "redirect" {
      for_each = var.enable_https ? [1] : []

      content {
        port        = "443"
        protocol    = "HTTPS"
        status_code = "HTTP_301"
      }
    }
  }

  tags = local.common_tags
}

# Optional HTTPS listener

resource "aws_lb_listener" "https" {
  count = var.enable_https ? 1 : 0

  load_balancer_arn = aws_lb.this.arn

  port     = 443
  protocol = "HTTPS"

  certificate_arn = var.certificate_arn
  ssl_policy      = var.ssl_policy

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }

  tags = local.common_tags

  lifecycle {
    precondition {
      condition = (
        var.certificate_arn != null &&
        var.certificate_arn != ""
      )

      error_message = "An ACM certificate ARN is required when HTTPS is enabled."
    }
  }
}

