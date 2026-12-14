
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


output "instance_ids" {
  value = {
    for name, instance in module.ec2 :
    name => instance.instance_id
  }
}

output "private_ips" {
  value = {
    for name, instance in module.ec2 :
    name => instance.private_ip
  }
}

output "ami_ids" {
  value = {
    for name, instance in module.ec2 :
    name => instance.ami_id
  }
}
