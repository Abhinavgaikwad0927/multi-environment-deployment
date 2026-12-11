
output "autoscaling_group_id" {
  description = "Auto Scaling Group ID"
  value       = aws_autoscaling_group.this.id
}

output "autoscaling_group_name" {
  description = "Auto Scaling Group name"
  value       = aws_autoscaling_group.this.name
}

output "autoscaling_group_arn" {
  description = "Auto Scaling Group ARN"
  value       = aws_autoscaling_group.this.arn
}

output "launch_template_id" {
  description = "EC2 Launch Template ID"
  value       = aws_launch_template.this.id
}

output "launch_template_name" {
  description = "EC2 Launch Template name"
  value       = aws_launch_template.this.name
}

output "launch_template_latest_version" {
  description = "Latest Launch Template version"
  value       = aws_launch_template.this.latest_version
}

output "ami_id" {
  description = "AMI ID used by application instances"
  value       = local.selected_ami_id
}

output "instance_type" {
  description = "EC2 instance type"
  value       = var.instance_type
}

output "min_size" {
  description = "Minimum ASG capacity"
  value       = aws_autoscaling_group.this.min_size
}

output "desired_capacity" {
  description = "Desired capacity recorded in Terraform state"
  value       = aws_autoscaling_group.this.desired_capacity
}

output "max_size" {
  description = "Maximum ASG capacity"
  value       = aws_autoscaling_group.this.max_size
}

output "target_group_arns" {
  description = "Target groups attached to the ASG"
  value       = aws_autoscaling_group.this.target_group_arns
}

output "subnet_ids" {
  description = "Subnets used by Auto Scaling instances"
  value       = aws_autoscaling_group.this.vpc_zone_identifier
}

output "cpu_scaling_policy_arn" {
  description = "CPU target tracking policy ARN"
  value       = try(aws_autoscaling_policy.cpu[0].arn, null)
}

output "cpu_scaling_enabled" {
  description = "Whether CPU target tracking is enabled"
  value       = var.enable_cpu_scaling
}

output "cpu_target_value" {
  description = "Configured CPU utilization target"
  value       = var.cpu_target_value
}

output "instance_refresh_enabled" {
  description = "Whether rolling instance refresh is enabled"
  value       = var.enable_instance_refresh
}

