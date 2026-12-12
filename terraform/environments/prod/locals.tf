
locals {
  environment = "prod"

  common_tags = {
    Project     = var.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
  }

  # ==========================================
  # Public and Private Subnets
  # ==========================================

  subnets = {
    public-1 = {
      cidr_block              = cidrsubnet(var.vpc_cidr, 8, 1)
      availability_zone       = var.availability_zones[0]
      subnet_type             = "public"
      map_public_ip_on_launch = false
    }

    public-2 = {
      cidr_block              = cidrsubnet(var.vpc_cidr, 8, 2)
      availability_zone       = var.availability_zones[1]
      subnet_type             = "public"
      map_public_ip_on_launch = false
    }

    private-1 = {
      cidr_block              = cidrsubnet(var.vpc_cidr, 8, 11)
      availability_zone       = var.availability_zones[0]
      subnet_type             = "private"
      map_public_ip_on_launch = false
    }

    private-2 = {
      cidr_block              = cidrsubnet(var.vpc_cidr, 8, 12)
      availability_zone       = var.availability_zones[1]
      subnet_type             = "private"
      map_public_ip_on_launch = false
    }
  }

  # ==========================================
  # ALB Ingress Rules
  # ==========================================

  alb_ingress = merge(
    {
      http = {
        description = "Public HTTP access"
        ip_protocol = "tcp"
        from_port   = 80
        to_port     = 80
        cidr_ipv4   = "0.0.0.0/0"
      }
    },
    var.enable_https ? {
      https = {
        description = "Public HTTPS access"
        ip_protocol = "tcp"
        from_port   = 443
        to_port     = 443
        cidr_ipv4   = "0.0.0.0/0"
      }
    } : {}
  )

  # ==========================================
  # ALB Egress Rules
  # ==========================================

  alb_egress = {
    application = {
      description = "Forward traffic to application targets"
      ip_protocol = "tcp"
      from_port   = 8080
      to_port     = 8080
      cidr_ipv4   = var.vpc_cidr
    }
  }

  # ==========================================
  # Application Egress Rules
  # ==========================================

  application_egress = {
    http = {
      description = "HTTP package repository access"
      ip_protocol = "tcp"
      from_port   = 80
      to_port     = 80
      cidr_ipv4   = "0.0.0.0/0"
    }

    https = {
      description = "HTTPS ECR SSM and package access"
      ip_protocol = "tcp"
      from_port   = 443
      to_port     = 443
      cidr_ipv4   = "0.0.0.0/0"
    }
  }

  # ==========================================
  # NAT Gateway Configuration
  # ==========================================

  nat_enabled = var.nat_gateway_mode != "disabled"

  private_to_public_subnet = {
    private-1 = "public-1"
    private-2 = "public-2"
  }

  private_nat_gateway_ids = {
    for private_key, public_key in local.private_to_public_subnet :
    private_key => module.nat.nat_gateway_ids[
      var.nat_gateway_mode == "single"
      ? var.single_nat_subnet_key
      : public_key
    ]
    if local.nat_enabled
  }
}

