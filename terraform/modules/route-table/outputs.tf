
output "public_route_table_id" {
  description = "Public route table ID"
  value       = try(aws_route_table.public[0].id, null)
}

output "private_route_table_ids" {
  description = "Map of private route table IDs"

  value = {
    for name, route_table in aws_route_table.private :
    name => route_table.id
  }
}

output "public_route_table_association_ids" {
  description = "Public subnet association IDs"

  value = {
    for name, association in aws_route_table_association.public :
    name => association.id
  }
}

output "private_route_table_association_ids" {
  description = "Private subnet association IDs"

  value = {
    for name, association in aws_route_table_association.private :
    name => association.id
  }
}

output "public_internet_route_id" {
  description = "Public internet route ID"
  value       = try(aws_route.public_internet[0].id, null)
}

output "private_nat_route_ids" {
  description = "Private NAT route IDs"

  value = {
    for name, route in aws_route.private_nat :
    name => route.id
  }
}

