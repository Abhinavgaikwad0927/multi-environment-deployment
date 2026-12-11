# Terraform Route Table Module

## Overview

Reusable Terraform module for managing public and private route tables across DEV, QA and PROD environments.

## Features

- Public route table creation
- Internet Gateway integration
- Private route tables
- Optional NAT Gateway routes
- Automatic subnet associations
- Input validation
- Environment-specific resource tagging

## Usage

```hcl
module "route_table" {
  source = "../../modules/route-table"

  environment = "dev"

  vpc_id              = module.vpc.vpc_id
  internet_gateway_id = module.igw.internet_gateway_id
  public_subnet_ids   = module.subnet.public_subnet_ids
  private_subnet_ids  = module.subnet.private_subnet_ids

  enable_nat_routes = false
}
```

## Environment Strategy

| Environment | Public Route | Private NAT Route |
|---|---|---|
| DEV | Enabled | Disabled |
| QA | Enabled | Disabled |
| PROD | Enabled | Configurable |

## Outputs

- public_route_table_id
- private_route_table_ids
- public_route_table_association_ids
- private_route_table_association_ids
- public_internet_route_id
- private_nat_route_ids

## Limitations

NAT Gateways must be provisioned separately.

Private subnets do not receive internet connectivity unless appropriate routes and network resources are configured.

Actual resource creation must be verified during environment integration.
