
output "security_group_id" {
  description = "ID of the created security group"
  value       = aws_security_group.this.id
}

output "security_group_arn" {
  description = "ARN of the created security group"
  value       = aws_security_group.this.arn
}

output "security_group_name" {
  description = "Name of the created security group"
  value       = aws_security_group.this.name
}

output "vpc_id" {
  description = "VPC ID associated with the security group"
  value       = aws_security_group.this.vpc_id
}

output "ingress_rule_ids" {
  description = "Map of ingress rule IDs"

  value = {
    for name, rule in aws_vpc_security_group_ingress_rule.this :
    name => rule.id
  }
}

output "egress_rule_ids" {
  description = "Map of egress rule IDs"

  value = {
    for name, rule in aws_vpc_security_group_egress_rule.this :
    name => rule.id
  }
}

