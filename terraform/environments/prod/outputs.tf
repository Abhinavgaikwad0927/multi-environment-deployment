
output "environment" {
  value = local.environment
}

output "aws_region" {
  value = var.aws_region
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "vpc_cidr" {
  value = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  value = module.subnet.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.subnet.private_subnet_ids
}

output "availability_zones" {
  value = var.availability_zones
}

output "internet_gateway_id" {
  value = module.igw.internet_gateway_id
}

output "public_route_table_id" {
  value = module.route_table.public_route_table_id
}

output "private_route_table_ids" {
  value = module.route_table.private_route_table_ids
}

output "alb_security_group_id" {
  value = module.alb_sg.security_group_id
}

output "application_security_group_id" {
  value = module.application_sg.security_group_id
}

output "iam_role_arn" {
  value = module.iam.role_arn
}

output "iam_instance_profile_name" {
  value = module.iam.instance_profile_name
}

output "ecr_repository_arn" {
  value = local.ecr_repository_arn
}

output "alb_arn" {
  value = module.alb.alb_arn
}

output "alb_dns_name" {
  value = module.alb.alb_dns_name
}

output "target_group_arn" {
  value = module.alb.target_group_arn
}

output "application_url" {
  value = module.alb.application_http_url
}

output "health_check_url" {
  value = "${module.alb.application_http_url}/health"
}

output "autoscaling_group_name" {
  value = module.autoscaling.autoscaling_group_name
}

output "autoscaling_group_arn" {
  value = module.autoscaling.autoscaling_group_arn
}

output "launch_template_id" {
  value = module.autoscaling.launch_template_id
}

output "launch_template_latest_version" {
  value = module.autoscaling.launch_template_latest_version
}

output "ami_id" {
  value = module.autoscaling.ami_id
}

output "min_size" {
  value = module.autoscaling.min_size
}

output "desired_capacity" {
  value = module.autoscaling.desired_capacity
}

output "max_size" {
  value = module.autoscaling.max_size
}

output "cpu_scaling_enabled" {
  value = module.autoscaling.cpu_scaling_enabled
}

output "cpu_target_value" {
  value = module.autoscaling.cpu_target_value
}

output "production_capacity_enabled" {
  value = var.enable_production_capacity
}

output "nat_gateway_mode" {
  description = "Production NAT Gateway mode"
  value       = module.nat.nat_gateway_mode
}

output "nat_gateway_count" {
  description = "Number of configured NAT Gateways"
  value       = module.nat.nat_gateway_count
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs by public subnet"
  value       = module.nat.nat_gateway_ids
}

output "nat_gateway_public_ips" {
  description = "NAT Gateway public IPv4 addresses"
  value       = module.nat.nat_gateway_public_ips
}

output "elastic_ip_allocation_ids" {
  description = "NAT Elastic IP allocation IDs"
  value       = module.nat.elastic_ip_allocation_ids
}

output "private_nat_gateway_ids" {
  description = "Private subnet to NAT Gateway mapping"
  value       = local.private_nat_gateway_ids
}

output "private_nat_route_ids" {
  description = "Private subnet NAT route IDs"
  value       = module.route_table.private_nat_route_ids
}

output "deployment_metadata" {
  description = "Standardized production deployment metadata"

  value = {
    schema_version = 1

    project_name = var.project_name
    environment  = local.environment
    aws_region   = var.aws_region

    account_id = data.aws_caller_identity.current.account_id

    deployment_strategy = "rolling"
    management_method   = "ssm"

    vpc_id = module.vpc.vpc_id

    public_subnet_ids  = module.subnet.public_subnet_ids
    private_subnet_ids = module.subnet.private_subnet_ids

    instance_id = null
    public_ip   = null
    private_ip  = null

    instance_type = var.instance_type
    ami_id        = module.autoscaling.ami_id

    security_group_id = module.application_sg.security_group_id

    iam_role_arn = module.iam.role_arn

    iam_instance_profile_name = module.iam.instance_profile_name

    ecr_repository_name = var.ecr_repository_name
    ecr_repository_arn  = local.ecr_repository_arn

    autoscaling_group_name = module.autoscaling.autoscaling_group_name

    launch_template_id = module.autoscaling.launch_template_id

    alb_dns_name = module.alb.alb_dns_name

    target_group_arn = module.alb.target_group_arn

    application_port = 8080

    application_url = format(
      "%s://%s",
      var.enable_https ? "https" : "http",
      module.alb.alb_dns_name
    )

    health_check_url = format(
      "%s://%s/health",
      var.enable_https ? "https" : "http",
      module.alb.alb_dns_name
    )

    manual_approval = true

    production_capacity_enabled = var.enable_production_capacity
  }
}

