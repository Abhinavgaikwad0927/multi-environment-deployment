
output "subnet_ids" {
  description = "Map of all subnet IDs"

  value = {
    for name, subnet in aws_subnet.this :
    name => subnet.id
  }
}

output "public_subnet_ids" {
  description = "Map of public subnet IDs"

  value = {
    for name, subnet in aws_subnet.this :
    name => subnet.id
    if var.subnets[name].subnet_type == "public"
  }
}

output "private_subnet_ids" {
  description = "Map of private subnet IDs"

  value = {
    for name, subnet in aws_subnet.this :
    name => subnet.id
    if var.subnets[name].subnet_type == "private"
  }
}

output "subnet_cidr_blocks" {
  description = "Map of subnet CIDR blocks"

  value = {
    for name, subnet in aws_subnet.this :
    name => subnet.cidr_block
  }
}

output "subnet_availability_zones" {
  description = "Map of subnet Availability Zones"

  value = {
    for name, subnet in aws_subnet.this :
    name => subnet.availability_zone
  }
}

output "subnet_details" {
  description = "Detailed information about all subnets"

  value = {
    for name, subnet in aws_subnet.this :
    name => {
      id                = subnet.id
      cidr_block        = subnet.cidr_block
      availability_zone = subnet.availability_zone
      subnet_type       = var.subnets[name].subnet_type
      arn               = subnet.arn
    }
  }
}

