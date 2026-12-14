output "environment" {
  description = "Monitoring environment"
  value       = local.environment
}

output "aws_region" {
  description = "AWS deployment region"
  value       = var.aws_region
}

output "vpc_id" {
  description = "Monitoring VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "Monitoring VPC CIDR"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_id" {
  description = "Monitoring public subnet ID"
  value       = module.subnet.public_subnet_ids["public-1"]
}

output "internet_gateway_id" {
  description = "Monitoring Internet Gateway ID"
  value       = module.internet_gateway.internet_gateway_id
}

output "public_route_table_id" {
  description = "Monitoring public route table ID"
  value       = module.route_table.public_route_table_id
}
output "security_group_id" {
  description = "Monitoring security group ID"
  value       = module.security_group.security_group_id
}

output "iam_role_name" {
  description = "Monitoring EC2 IAM role name"
  value       = module.iam.role_name
}

output "iam_role_arn" {
  description = "Monitoring EC2 IAM role ARN"
  value       = module.iam.role_arn
}

output "iam_instance_profile_name" {
  description = "Monitoring EC2 instance profile"
  value       = module.iam.instance_profile_name
}

output "ssm_enabled" {
  description = "SSM permissions enabled"
  value       = module.iam.ssm_enabled
}
output "instance_id" {
  description = "Monitoring EC2 instance ID"
  value       = module.ec2.instance_id
}

output "instance_type" {
  description = "Monitoring EC2 instance type"
  value       = module.ec2.instance_type
}

output "public_ip" {
  description = "Monitoring EC2 public IP"
  value       = module.ec2.public_ip
}

output "private_ip" {
  description = "Monitoring EC2 private IP"
  value       = module.ec2.private_ip
}

output "availability_zone" {
  description = "Monitoring EC2 Availability Zone"
  value       = module.ec2.availability_zone
}

output "ami_id" {
  description = "Monitoring EC2 AMI ID"
  value       = module.ec2.ami_id
}

output "instance_state" {
  description = "Monitoring EC2 instance state"
  value       = module.ec2.instance_state
}

output "root_volume_id" {
  description = "Monitoring EC2 root EBS volume ID"
  value       = module.ec2.root_volume_id
}

output "ssm_command" {
  description = "Command to access monitoring EC2"

  value = "aws ssm start-session --target ${module.ec2.instance_id} --region ${var.aws_region}"
}
output "monitoring_metadata" {
  description = "Centralized monitoring infrastructure metadata"

  value = {
    project_name      = var.project_name
    environment       = local.environment
    aws_region        = var.aws_region
    vpc_id            = module.vpc.vpc_id
    vpc_cidr          = module.vpc.vpc_cidr_block
    subnet_id         = module.subnet.public_subnet_ids["public-1"]
    route_table_id    = module.route_table.public_route_table_id
    security_group_id = module.security_group.security_group_id
    instance_id       = module.ec2.instance_id
    instance_type     = module.ec2.instance_type
    private_ip        = module.ec2.private_ip
    public_ip         = module.ec2.public_ip
    availability_zone = module.ec2.availability_zone

    monitoring_ports = {
      prometheus        = 9090
      grafana           = 3000
      node_exporter     = 9100
      blackbox_exporter = 9115
      alertmanager      = 9093
    }
  }
}
output "vpc_peering_connection_ids" {
  description = "Monitoring VPC peering connection IDs"

  value = {
    for env, connection in aws_vpc_peering_connection.application :
    env => connection.id
  }
}

output "application_network_metadata" {
  description = "Discovered application network information"
  value       = local.application_environments
}
output "monitoring_to_application_route_ids" {
  description = "Routes from monitoring to application VPCs"

  value = {
    for env, route in aws_route.monitoring_to_application :
    env => route.id
  }
}

output "application_to_monitoring_route_ids" {
  description = "Application VPC return routes"

  value = {
    for name, route in aws_route.application_to_monitoring :
    name => route.id
  }
}
output "node_exporter_ingress_rule_ids" {
  description = "Node Exporter monitoring ingress rules"

  value = {
    for env, rule in aws_vpc_security_group_ingress_rule.node_exporter :
    env => rule.id
  }
}

output "application_health_ingress_rule_ids" {
  description = "Application health monitoring ingress rules"

  value = {
    for env, rule in aws_vpc_security_group_ingress_rule.application_health :
    env => rule.id
  }
}
