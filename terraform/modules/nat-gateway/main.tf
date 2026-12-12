
locals {
  common_tags = merge(
    var.tags,
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Component   = "NATGateway"
    }
  )

  selected_subnets = {
    for key, subnet_id in var.public_subnet_ids :
    key => subnet_id
    if(
      var.nat_gateway_mode == "per_az" ||
      (
        var.nat_gateway_mode == "single" &&
        key == var.single_nat_subnet_key
      )
    )
  }
}

resource "terraform_data" "validation" {
  input = var.nat_gateway_mode

  lifecycle {
    precondition {
      condition = (
        var.nat_gateway_mode == "disabled" ||
        length(var.public_subnet_ids) > 0
      )

      error_message = "At least one public subnet is required when NAT is enabled."
    }

    precondition {
      condition = (
        var.nat_gateway_mode != "single" ||
        contains(
          keys(var.public_subnet_ids),
          var.single_nat_subnet_key
        )
      )

      error_message = "The selected single NAT subnet does not exist."
    }
  }
}

# ==========================================
# Elastic IP Allocation
# ==========================================

resource "aws_eip" "nat" {
  for_each = local.selected_subnets

  domain = "vpc"

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-${var.environment}-${each.key}-nat-eip"
    }
  )

  depends_on = [
    terraform_data.validation
  ]
}

# ==========================================
# Public NAT Gateway
# ==========================================

resource "aws_nat_gateway" "this" {
  for_each = local.selected_subnets

  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = each.value

  connectivity_type = "public"

  tags = merge(
    local.common_tags,
    {
      Name = "${var.project_name}-${var.environment}-${each.key}-nat"
    }
  )
}

