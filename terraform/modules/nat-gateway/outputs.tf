
output "nat_gateway_ids" {
  description = "NAT Gateway IDs by public subnet key"

  value = {
    for key, nat in aws_nat_gateway.this :
    key => nat.id
  }
}

output "nat_gateway_public_ips" {
  description = "NAT public IPv4 addresses"

  value = {
    for key, eip in aws_eip.nat :
    key => eip.public_ip
  }
}

output "elastic_ip_allocation_ids" {
  description = "Elastic IP allocation IDs"

  value = {
    for key, eip in aws_eip.nat :
    key => eip.id
  }
}

output "nat_gateway_subnet_ids" {
  description = "Public subnet IDs hosting NAT Gateways"

  value = {
    for key, nat in aws_nat_gateway.this :
    key => nat.subnet_id
  }
}

output "nat_gateway_count" {
  description = "Number of configured NAT Gateways"
  value       = length(local.selected_subnets)
}

output "nat_gateway_mode" {
  description = "Configured NAT deployment mode"
  value       = var.nat_gateway_mode
}

