
output "environment" {
  description = "Deployment environment"
  value       = local.environment
}

output "aws_region" {
  description = "AWS region"
  value       = var.aws_region
}

output "vpc_id" {
  description = "DEV VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "DEV VPC CIDR"
  value       = module.vpc.vpc_cidr_block
}

output "public_subnet_ids" {
  description = "DEV public subnet IDs"
  value       = module.subnet.public_subnet_ids
}

output "internet_gateway_id" {
  description = "DEV Internet Gateway ID"
  value       = module.igw.internet_gateway_id
}

output "public_route_table_id" {
  description = "DEV public route table ID"
  value       = module.route_table.public_route_table_id
}

output "security_group_id" {
  description = "Application security group ID"
  value       = module.application_sg.security_group_id
}

output "instance_id" {
  description = "DEV EC2 instance ID"
  value       = module.ec2.instance_id
}

output "instance_type" {
  description = "DEV EC2 instance type"
  value       = module.ec2.instance_type
}

output "public_ip" {
  description = "DEV public IP address"
  value       = module.ec2.public_ip
}

output "private_ip" {
  description = "DEV private IP address"
  value       = module.ec2.private_ip
}

output "availability_zone" {
  description = "DEV Availability Zone"
  value       = module.ec2.availability_zone
}

output "ami_id" {
  description = "AMI used by DEV EC2"
  value       = module.ec2.ami_id
}

output "iam_role_arn" {
  description = "DEV application IAM role ARN"
  value       = module.iam.role_arn
}

output "iam_instance_profile_name" {
  description = "DEV EC2 IAM instance profile"
  value       = module.iam.instance_profile_name
}

output "ecr_repository_arn" {
  description = "Expected shared ECR repository ARN"
  value       = local.ecr_repository_arn
}

output "application_url" {
  description = "DEV application URL after deployment"
  value       = "http://${module.ec2.public_ip}:8080"
}

output "health_check_url" {
  description = "DEV health endpoint after deployment"
  value       = "http://${module.ec2.public_ip}:8080/health"
}

output "ssh_command" {
  description = "SSH command when SSH is enabled"

  value = var.enable_ssh ? (
    "ssh ubuntu@${module.ec2.public_ip}"
  ) : null
}




output "instance_ids" {
  value = {
    application = module.ec2.instance_id
  }
}
