# Monitoring VPC
module "vpc" {
  source = "../../modules/vpc"

  project_name = var.project_name
  environment  = local.environment
  vpc_cidr     = var.vpc_cidr

  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = local.common_tags
}

# Monitoring Public Subnet
module "subnet" {
  source = "../../modules/subnet"

  project_name = var.project_name
  environment  = local.environment
  vpc_id       = module.vpc.vpc_id

  subnets = {
    public-1 = {
      cidr_block              = var.public_subnet_cidr
      availability_zone       = var.availability_zone
      subnet_type             = "public"
      map_public_ip_on_launch = false
    }
  }

  tags = local.common_tags
}

# Internet Gateway
module "internet_gateway" {
  source = "../../modules/internet-gateway"

  project_name = var.project_name
  environment  = local.environment
  vpc_id       = module.vpc.vpc_id

  tags = local.common_tags
}

# Public Route Table
module "route_table" {
  source = "../../modules/route-table"

  project_name = var.project_name
  environment  = local.environment
  vpc_id       = module.vpc.vpc_id

  internet_gateway_id = module.internet_gateway.internet_gateway_id
  public_subnet_ids   = module.subnet.public_subnet_ids

  enable_nat_routes = false

  tags = local.common_tags
}
# Monitoring Security Group
module "security_group" {
  source = "../../modules/security-group"

  project_name = var.project_name
  environment  = local.environment

  name        = "monitoring"
  description = "Security group for centralized monitoring"
  vpc_id      = module.vpc.vpc_id

  ingress_rules = {}

  egress_rules = {
    http = {
      description = "HTTP outbound access"
      ip_protocol = "tcp"
      from_port   = 80
      to_port     = 80
      cidr_ipv4   = "0.0.0.0/0"
    }

    https = {
      description = "HTTPS and AWS SSM access"
      ip_protocol = "tcp"
      from_port   = 443
      to_port     = 443
      cidr_ipv4   = "0.0.0.0/0"
    }

    dev_metrics = {
      description = "DEV Node Exporter"
      ip_protocol = "tcp"
      from_port   = 9100
      to_port     = 9100
      cidr_ipv4   = "10.10.0.0/16"
    }

    qa_metrics = {
      description = "QA Node Exporter"
      ip_protocol = "tcp"
      from_port   = 9100
      to_port     = 9100
      cidr_ipv4   = "10.20.0.0/16"
    }

    prod_metrics = {
      description = "PROD Node Exporter"
      ip_protocol = "tcp"
      from_port   = 9100
      to_port     = 9100
      cidr_ipv4   = "10.30.0.0/16"
    }

    dev_application = {
      description = "DEV application monitoring"
      ip_protocol = "tcp"
      from_port   = 8080
      to_port     = 8080
      cidr_ipv4   = "10.10.0.0/16"
    }

    qa_application = {
      description = "QA application monitoring"
      ip_protocol = "tcp"
      from_port   = 8080
      to_port     = 8080
      cidr_ipv4   = "10.20.0.0/16"
    }

    prod_application = {
      description = "PROD application monitoring"
      ip_protocol = "tcp"
      from_port   = 8080
      to_port     = 8080
      cidr_ipv4   = "10.30.0.0/16"
    }
  }

  tags = local.common_tags
}
# Monitoring IAM Role and Instance Profile
module "iam" {
  source = "../../modules/iam"

  project_name = var.project_name
  environment  = local.environment

  name = "monitoring"

  enable_ssm        = true
  enable_cloudwatch = false

  ecr_repository_arns = []

  tags = local.common_tags
}
# Centralized Monitoring EC2
module "ec2" {
  source = "../../modules/ec2"

  project_name = var.project_name
  environment  = local.environment

  name          = "monitoring"
  instance_type = var.instance_type
  ami_id        = var.ami_id

  subnet_id = module.subnet.public_subnet_ids["public-1"]

  security_group_ids = [
    module.security_group.security_group_id
  ]

  associate_public_ip_address = true

  iam_instance_profile = module.iam.instance_profile_name

  root_volume_size = var.root_volume_size

  enable_detailed_monitoring = false

  enable_termination_protection = false

  user_data = file("${path.module}/user-data.sh")

  user_data_replace_on_change = false

  tags = local.common_tags

  depends_on = [
    module.route_table,
    module.iam
  ]
}