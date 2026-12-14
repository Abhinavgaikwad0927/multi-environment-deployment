# VPC peering between monitoring and application environments
resource "aws_vpc_peering_connection" "application" {
  for_each = local.application_environments

  vpc_id      = module.vpc.vpc_id
  peer_vpc_id = each.value.vpc_id

  auto_accept = true

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-monitoring-to-${each.key}"
  })
}
# Routes from monitoring to application VPCs
resource "aws_route" "monitoring_to_application" {
  for_each = local.application_environments

  route_table_id = module.route_table.public_route_table_id

  destination_cidr_block = each.value.vpc_cidr

  vpc_peering_connection_id = (
    aws_vpc_peering_connection.application[each.key].id
  )
}
# Return routes from application VPCs to monitoring
resource "aws_route" "application_to_monitoring" {
  for_each = local.application_return_routes

  route_table_id = each.value.route_table_id

  destination_cidr_block = module.vpc.vpc_cidr_block

  vpc_peering_connection_id = (
    aws_vpc_peering_connection.application[
      each.value.environment
    ].id
  )
}
# Allow monitoring server to collect system metrics
resource "aws_vpc_security_group_ingress_rule" "node_exporter" {
  for_each = local.application_environments

  security_group_id = each.value.security_group_id

  description = "Node Exporter access from monitoring"

  ip_protocol = "tcp"
  from_port   = 9100
  to_port     = 9100

  referenced_security_group_id = module.security_group.security_group_id

  tags = merge(local.common_tags, {
    Name = "${each.key}-node-exporter-monitoring"
  })

  depends_on = [
    aws_vpc_peering_connection.application
  ]
}
# Allow monitoring server to probe application health
resource "aws_vpc_security_group_ingress_rule" "application_health" {
  for_each = local.application_environments

  security_group_id = each.value.security_group_id

  description = "Application health checks from monitoring"

  ip_protocol = "tcp"
  from_port   = 8080
  to_port     = 8080

  referenced_security_group_id = module.security_group.security_group_id

  tags = merge(local.common_tags, {
    Name = "${each.key}-application-health-monitoring"
  })

  depends_on = [
    aws_vpc_peering_connection.application
  ]
}
