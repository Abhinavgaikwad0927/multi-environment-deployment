
output "alb_id" {
  description = "Application Load Balancer ID"
  value       = aws_lb.this.id
}

output "alb_arn" {
  description = "Application Load Balancer ARN"
  value       = aws_lb.this.arn
}

output "alb_name" {
  description = "Application Load Balancer name"
  value       = aws_lb.this.name
}

output "alb_dns_name" {
  description = "Application Load Balancer DNS name"
  value       = aws_lb.this.dns_name
}

output "alb_zone_id" {
  description = "Canonical hosted zone ID for Route 53 integration"
  value       = aws_lb.this.zone_id
}

output "target_group_arn" {
  description = "Target group ARN for Auto Scaling integration"
  value       = aws_lb_target_group.this.arn
}

output "target_group_name" {
  description = "Application target group name"
  value       = aws_lb_target_group.this.name
}

output "http_listener_arn" {
  description = "HTTP listener ARN"
  value       = aws_lb_listener.http.arn
}

output "https_listener_arn" {
  description = "HTTPS listener ARN when enabled"
  value       = try(aws_lb_listener.https[0].arn, null)
}

output "application_http_url" {
  description = "HTTP entry point for the application"
  value       = "http://${aws_lb.this.dns_name}"
}

output "https_enabled" {
  description = "Whether HTTPS is configured"
  value       = var.enable_https
}

output "security_group_ids" {
  description = "Security groups attached to the ALB"
  value       = aws_lb.this.security_groups
}

output "subnet_ids" {
  description = "Subnets used by the ALB"
  value       = aws_lb.this.subnets
}

output "target_port" {
  description = "Application target port"
  value       = var.target_port
}

