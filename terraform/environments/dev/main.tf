
# ==========================================
# 1. VPC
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
# 2. Public Subnet
# ==========================================

module "subnet" {
  source = "../../modules/subnet"

  project_name = var.project_name
  environment  = local.environment

  vpc_id = module.vpc.vpc_id

  subnets = local.public_subnets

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
# 4. Route Table
# ==========================================

module "route_table" {
  source = "../../modules/route-table"

  project_name = var.project_name
  environment  = local.environment

  vpc_id              = module.vpc.vpc_id
  internet_gateway_id = module.igw.internet_gateway_id

  public_subnet_ids  = module.subnet.public_subnet_ids
  private_subnet_ids = module.subnet.private_subnet_ids

  enable_nat_routes = false

  tags = local.common_tags
}

# ==========================================
# 5. Application Security Group
# ==========================================

module "application_sg" {
  source = "../../modules/security-group"

  project_name = var.project_name
  environment  = local.environment

  name        = "application"
  description = "DEV application security group"

  vpc_id = module.vpc.vpc_id

  ingress_rules = local.application_ingress
  egress_rules  = local.application_egress

  tags = local.common_tags
}

# ==========================================
# 6. IAM Role and Instance Profile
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
  enable_cloudwatch = false

  tags = local.common_tags
}

# ==========================================
# 7. Application EC2 Instance
# ==========================================

module "ec2" {
  source = "../../modules/ec2"

  project_name = var.project_name
  environment  = local.environment

  name          = "application"
  instance_type = var.instance_type
  ami_id        = var.ami_id

  subnet_id = module.subnet.public_subnet_ids["public-1"]

  security_group_ids = [
    module.application_sg.security_group_id
  ]

  associate_public_ip_address = true

  key_name = var.enable_ssh ? var.key_name : null

  iam_instance_profile = module.iam.instance_profile_name

  root_volume_size = var.root_volume_size

  enable_detailed_monitoring = var.enable_detailed_monitoring

  enable_termination_protection = false

  tags = local.common_tags

  depends_on = [
    module.route_table,
    module.application_sg,
    module.iam
  ]

  user_data = join("\n", [
    file("${path.module}/user-data.sh"),
    file("${path.module}/../../scripts/bootstrap-common.sh")
  ])

  user_data_replace_on_change = true

}

