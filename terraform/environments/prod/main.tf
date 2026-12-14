
# ==========================================
# 1. Production VPC
# ==========================================

module "vpc" {
  source = "../../modules/vpc"

  project_name = var.project_name
  environment  = local.environment

  vpc_cidr = var.vpc_cidr

  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = local.common_tags

  depends_on = [
    terraform_data.configuration_validation
  ]
}

# ==========================================
# 2. Public and Private Subnets
# ==========================================

module "subnet" {
  source = "../../modules/subnet"

  project_name = var.project_name
  environment  = local.environment

  vpc_id  = module.vpc.vpc_id
  subnets = local.subnets

  tags = local.common_tags
}

# ==========================================
# 3. Internet Gateway
# ==========================================

module "igw" {
  source = "../../modules/internet-gateway"

  project_name = var.project_name
  environment  = local.environment

  vpc_id = module.vpc.vpc_id

  tags = local.common_tags
}

# ==========================================
# NAT Gateway
# ==========================================

module "nat" {
  source = "../../modules/nat-gateway"

  project_name = var.project_name
  environment  = local.environment

  public_subnet_ids = module.subnet.public_subnet_ids

  nat_gateway_mode      = var.nat_gateway_mode
  single_nat_subnet_key = var.single_nat_subnet_key

  tags = local.common_tags

  depends_on = [
    module.igw
  ]
}

# ==========================================
# 4. Route Tables
# ==========================================


# ==========================================
# Public and Private Route Tables
# ==========================================

module "route_table" {
  source = "../../modules/route-table"

  project_name = var.project_name
  environment  = local.environment

  vpc_id              = module.vpc.vpc_id
  internet_gateway_id = module.igw.internet_gateway_id

  public_subnet_ids  = module.subnet.public_subnet_ids
  private_subnet_ids = module.subnet.private_subnet_ids

  enable_nat_routes = local.nat_enabled

  nat_gateway_ids = local.private_nat_gateway_ids

  tags = local.common_tags
}


# ==========================================
# 5. ALB Security Group
# ==========================================

module "alb_sg" {
  source = "../../modules/security-group"

  project_name = var.project_name
  environment  = local.environment

  name        = "alb"
  description = "Production load balancer security group"

  vpc_id = module.vpc.vpc_id

  ingress_rules = local.alb_ingress
  egress_rules  = local.alb_egress

  tags = local.common_tags
}

# ==========================================
# 6. Application Security Group
# ==========================================

module "application_sg" {
  source = "../../modules/security-group"

  project_name = var.project_name
  environment  = local.environment

  name        = "application"
  description = "Production private application security group"

  vpc_id = module.vpc.vpc_id

  ingress_rules = {
    application = {
      description                  = "Application traffic from ALB only"
      ip_protocol                  = "tcp"
      from_port                    = 8080
      to_port                      = 8080
      referenced_security_group_id = module.alb_sg.security_group_id
    }
  }

  egress_rules = local.application_egress

  tags = local.common_tags
}

# ==========================================
# 7. IAM Role and Instance Profile
# ==========================================

module "iam" {
  source = "../../modules/iam"

  project_name = var.project_name
  environment  = local.environment

  name = "application"

  ecr_repository_arns = [
    local.ecr_repository_arn
  ]

  enable_ssm        = true
  enable_cloudwatch = true

  tags = local.common_tags
}

# ==========================================
# 8. Application Load Balancer
# ==========================================

module "alb" {
  source = "../../modules/alb"

  project_name = var.project_name
  environment  = local.environment

  vpc_id = module.vpc.vpc_id

  subnet_ids = values(
    module.subnet.public_subnet_ids
  )

  security_group_ids = [
    module.alb_sg.security_group_id
  ]

  internal = false

  target_port = 8080

  health_check_path     = "/health"
  health_check_interval = 30
  health_check_timeout  = 5

  healthy_threshold   = 2
  unhealthy_threshold = 3

  health_check_matcher = "200"

  deregistration_delay = 30
  idle_timeout         = 60

  enable_deletion_protection = var.enable_alb_deletion_protection

  enable_https    = var.enable_https
  certificate_arn = var.certificate_arn

  tags = local.common_tags

  depends_on = [
    module.route_table,
    module.alb_sg
  ]
}

# 9. Production EC2 Instances

module "ec2" {
  source = "../../modules/ec2"

  for_each = toset(["private-1", "private-2"])

  project_name = var.project_name
  environment  = local.environment
  name         = "application-${each.key}"

  instance_type = var.instance_type
  ami_id        = var.ami_id

  subnet_id = module.subnet.private_subnet_ids[each.key]

  security_group_ids = [
    module.application_sg.security_group_id
  ]

  associate_public_ip_address = false

  iam_instance_profile = module.iam.instance_profile_name

  root_volume_size = var.root_volume_size

  user_data = join("\n", [
    file("${path.module}/user-data.sh"),
    file("${path.module}/../../scripts/bootstrap-common.sh")
  ])

  tags = local.common_tags

  depends_on = [
    module.route_table,
    module.iam
  ]
}
# 10. ALB Target Group Attachments

resource "aws_lb_target_group_attachment" "application" {
  for_each = module.ec2

  target_group_arn = module.alb.target_group_arn
  target_id        = each.value.instance_id
  port             = 8080
}
