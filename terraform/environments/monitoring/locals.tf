locals {
  environment = "monitoring"

  common_tags = {
    Project     = var.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
    Purpose     = "Centralized-Monitoring"
  }

  application_environments = {
    for env, state in data.terraform_remote_state.application :

    env => {
      vpc_id   = state.outputs.vpc_id
      vpc_cidr = state.outputs.vpc_cidr

      route_table_ids = env == "prod" ? (
        values(state.outputs.private_route_table_ids)
        ) : [
        state.outputs.public_route_table_id
      ]

      security_group_id = env == "prod" ? (
        state.outputs.application_security_group_id
      ) : state.outputs.security_group_id
    }
  }

  application_return_routes = merge({}, [
    for env, network in local.application_environments : {
      for index, route_table_id in network.route_table_ids :

      "${env}-${index}" => {
        environment    = env
        route_table_id = route_table_id
      }
    }
  ]...)
}
