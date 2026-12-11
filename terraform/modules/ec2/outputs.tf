
output "instance_id" {
  description = "ID of the EC2 instance"
  value       = aws_instance.this.id
}

output "instance_arn" {
  description = "ARN of the EC2 instance"
  value       = aws_instance.this.arn
}

output "instance_name" {
  description = "Name of the EC2 instance"
  value       = aws_instance.this.tags["Name"]
}

output "instance_type" {
  description = "EC2 instance type"
  value       = aws_instance.this.instance_type
}

output "public_ip" {
  description = "Public IPv4 address"
  value       = aws_instance.this.public_ip
}

output "private_ip" {
  description = "Private IPv4 address"
  value       = aws_instance.this.private_ip
}

output "public_dns" {
  description = "Public DNS hostname"
  value       = aws_instance.this.public_dns
}

output "private_dns" {
  description = "Private DNS hostname"
  value       = aws_instance.this.private_dns
}

output "availability_zone" {
  description = "Availability Zone of the instance"
  value       = aws_instance.this.availability_zone
}

output "subnet_id" {
  description = "Subnet ID of the instance"
  value       = aws_instance.this.subnet_id
}

output "security_group_ids" {
  description = "Attached security group IDs"
  value       = aws_instance.this.vpc_security_group_ids
}

output "ami_id" {
  description = "AMI used by the instance"
  value       = aws_instance.this.ami
}

output "root_volume_id" {
  description = "Root EBS volume ID"
  value       = aws_instance.this.root_block_device[0].volume_id
}

output "instance_state" {
  description = "Current EC2 instance state"
  value       = aws_instance.this.instance_state
}

output "iam_instance_profile" {
  description = "Attached IAM instance profile"
  value       = aws_instance.this.iam_instance_profile
}

