# Terraform Subnet Module

## Overview

Reusable Terraform module for creating multiple public and private subnets within an AWS VPC.

## Features

- Multiple subnet creation using for_each
- Configurable IPv4 CIDR blocks
- Availability Zone configuration
- Public and private subnet classification
- Configurable public IP assignment
- Input validation
- Standard resource tagging
- Filtered subnet outputs

## Usage

```hcl
module "subnet" {
  source = "../../modules/subnet"

  environment = "dev"
  vpc_id      = module.vpc.vpc_id

  subnets = {
    public-1 = {
      cidr_block              = "10.10.1.0/24"
      availability_zone       = "ap-south-1a"
      subnet_type             = "public"
      map_public_ip_on_launch = true
    }
  }
}
```

## Inputs

| Variable | Type | Required |
|---|---|---|
| project_name | string | No |
| environment | string | Yes |
| vpc_id | string | Yes |
| subnets | map(object) | Yes |
| tags | map(string) | No |

## Outputs

- subnet_ids
- public_subnet_ids
- private_subnet_ids
- subnet_cidr_blocks
- subnet_availability_zones
- subnet_details

## Dependencies

The module requires an existing VPC ID.

## Networking

Public and private subnet classifications are used for tagging and output filtering. Actual internet connectivity depends on route table associations, internet gateways, NAT gateways and resource-level networking configuration.

Private subnets do not automatically assign public IPv4 addresses.

## Supported Environments

- DEV
- QA
- PROD
