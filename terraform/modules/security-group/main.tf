
locals {
  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  )
}

# Security group

resource "aws_security_group" "this" {
  name_prefix = "${var.project_name}-${var.environment}-${var.name}-"
  description = var.description
  vpc_id      = var.vpc_id

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-${var.environment}-${var.name}-sg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# Inbound security group rules

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = var.ingress_rules

  security_group_id = aws_security_group.this.id

  description = each.value.description
  ip_protocol = each.value.ip_protocol

  from_port = each.value.from_port
  to_port   = each.value.to_port

  cidr_ipv4 = each.value.cidr_ipv4

  referenced_security_group_id = (
    each.value.referenced_security_group_id
  )

  tags = merge(
    local.common_tags,
    {
      Name = "${var.environment}-${var.name}-ingress-${each.key}"
    }
  )
}

# Outbound security group rules

resource "aws_vpc_security_group_egress_rule" "this" {
  for_each = var.egress_rules

  security_group_id = aws_security_group.this.id

  description = each.value.description
  ip_protocol = each.value.ip_protocol

  from_port = each.value.from_port
  to_port   = each.value.to_port

  cidr_ipv4 = each.value.cidr_ipv4

  referenced_security_group_id = (
    each.value.referenced_security_group_id
  )

  tags = merge(
    local.common_tags,
    {
      Name = "${var.environment}-${var.name}-egress-${each.key}"
    }
  )
}

