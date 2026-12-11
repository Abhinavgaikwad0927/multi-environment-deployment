
locals {
  environment = "dev"

  common_tags = {
    Project     = var.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
  }

  public_subnets = {
    public-1 = {
      cidr_block              = var.public_subnet_cidr
      availability_zone       = var.availability_zone
      subnet_type             = "public"
      map_public_ip_on_launch = true
    }
  }

  application_ingress = merge(
    {
      application = {
        description = "Application access from trusted IP"
        ip_protocol = "tcp"
        from_port   = 8080
        to_port     = 8080
        cidr_ipv4   = var.admin_cidr
      }
    },
    var.enable_ssh ? {
      ssh = {
        description = "SSH access from trusted administrator"
        ip_protocol = "tcp"
        from_port   = 22
        to_port     = 22
        cidr_ipv4   = var.admin_cidr
      }
    } : {}
  )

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
}

