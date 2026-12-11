
output "internet_gateway_id" {
  description = "ID of the created Internet Gateway"
  value       = aws_internet_gateway.this.id
}

output "internet_gateway_arn" {
  description = "ARN of the created Internet Gateway"
  value       = aws_internet_gateway.this.arn
}

output "vpc_id" {
  description = "ID of the VPC attached to the Internet Gateway"
  value       = aws_internet_gateway.this.vpc_id
}

