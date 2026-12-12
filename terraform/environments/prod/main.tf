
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

# ==========================================
# 9. Auto Scaling Group
# ==========================================

module "autoscaling" {
  source = "../../modules/autoscaling"

  project_name = var.project_name
  environment  = local.environment

  instance_type = var.instance_type
  ami_id        = var.ami_id

  subnet_ids = values(
    module.subnet.private_subnet_ids
  )

  security_group_ids = [
    module.application_sg.security_group_id
  ]

  iam_instance_profile_name = module.iam.instance_profile_name

  target_group_arns = [
    module.alb.target_group_arn
  ]

  key_name = null

  # Keep production instances disabled until ready.
  min_size = (
    var.enable_production_capacity ? var.min_size : 0
  )

  desired_capacity = (
    var.enable_production_capacity ? var.desired_capacity : 0
  )

  max_size = (
    var.enable_production_capacity ? var.max_size : 0
  )

  root_volume_size = var.root_volume_size
  root_volume_type = "gp3"

  enable_detailed_monitoring = var.enable_detailed_monitoring

  health_check_grace_period = 900
  default_instance_warmup   = 300

  enable_cpu_scaling = (
    var.enable_production_capacity &&
    var.enable_cpu_scaling
  )

  cpu_target_value = var.cpu_target_value

  enable_instance_refresh = true

  min_healthy_percentage = 100
  max_healthy_percentage = 150


  user_data = join("\n", [
    file("${path.module}/user-data.sh"),

    format(
      "export PROJECT_NAME='%s'\nexport ECR_REPOSITORY_NAME='%s'",
      var.project_name,
      var.ecr_repository_name
    ),

    file("${path.module}/../../scripts/bootstrap-common.sh"),

    file("${path.module}/../../scripts/bootstrap-production.sh")
  ])


  tags = local.common_tags

  depends_on = [
    terraform_data.configuration_validation,
    module.route_table,
    module.application_sg,
    module.alb,
    module.iam,
    aws_iam_role_policy.production_release
  ]
}

