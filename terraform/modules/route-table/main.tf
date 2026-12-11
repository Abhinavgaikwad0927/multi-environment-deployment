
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

# Public route table

resource "aws_route_table" "public" {
  count = length(var.public_subnet_ids) > 0 ? 1 : 0

  vpc_id = var.vpc_id

  tags = merge(local.common_tags, {
    Name      = "${var.project_name}-${var.environment}-public-rt"
    RouteType = "public"
  })

  lifecycle {
    precondition {
      condition     = var.internet_gateway_id != null
      error_message = "An Internet Gateway ID is required when public subnets are configured."
    }
  }
}

# Public internet route

resource "aws_route" "public_internet" {
  count = length(var.public_subnet_ids) > 0 ? 1 : 0

  route_table_id         = aws_route_table.public[0].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = var.internet_gateway_id
}

# Public subnet associations

resource "aws_route_table_association" "public" {
  for_each = var.public_subnet_ids

  subnet_id      = each.value
  route_table_id = aws_route_table.public[0].id
}

# Private route tables

resource "aws_route_table" "private" {
  for_each = var.private_subnet_ids

  vpc_id = var.vpc_id

  tags = merge(local.common_tags, {
    Name      = "${var.project_name}-${var.environment}-${each.key}-rt"
    RouteType = "private"
  })

  lifecycle {
    precondition {
      condition = (
        !var.enable_nat_routes ||
        contains(keys(var.nat_gateway_ids), each.key)
      )

      error_message = "Each private subnet requires a NAT Gateway ID when NAT routes are enabled."
    }

    precondition {
      condition     = !contains(keys(var.public_subnet_ids), each.key)
      error_message = "A subnet name cannot appear in both public and private subnet maps."
    }
  }
}

# Optional private NAT routes

resource "aws_route" "private_nat" {
  for_each = var.enable_nat_routes ? var.private_subnet_ids : {}

  route_table_id         = aws_route_table.private[each.key].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = lookup(var.nat_gateway_ids, each.key, null)
}

# Private subnet associations

resource "aws_route_table_association" "private" {
  for_each = var.private_subnet_ids

  subnet_id      = each.value
  route_table_id = aws_route_table.private[each.key].id
}

