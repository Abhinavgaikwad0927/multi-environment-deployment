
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

output "deployment_metadata" {
  description = "Standardized deployment metadata for automation"

  value = {
    schema_version = 1

    project_name = var.project_name
    environment  = local.environment
    aws_region   = var.aws_region

    account_id = data.aws_caller_identity.current.account_id

    deployment_strategy = "single-instance"
    management_method   = "ssm"

    vpc_id = module.vpc.vpc_id

    public_subnet_ids  = module.subnet.public_subnet_ids
    private_subnet_ids = module.subnet.private_subnet_ids

    instance_id = module.ec2.instance_id
    public_ip   = module.ec2.public_ip
    private_ip  = module.ec2.private_ip

    instance_type = var.instance_type
    ami_id        = module.ec2.ami_id

    security_group_id = module.application_sg.security_group_id

    iam_role_arn = module.iam.role_arn

    iam_instance_profile_name = module.iam.instance_profile_name

    ecr_repository_name = var.ecr_repository_name
    ecr_repository_arn  = local.ecr_repository_arn

    autoscaling_group_name = null
    launch_template_id     = null
    alb_dns_name           = null
    target_group_arn       = null

    application_port = 8080

    application_url = "http://${module.ec2.public_ip}:8080"

    health_check_url = "http://${module.ec2.public_ip}:8080/health"

    manual_approval = false

    production_capacity_enabled = null
  }
}

