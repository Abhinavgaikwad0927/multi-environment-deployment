# Terraform VPC Module

## Overview

Reusable Terraform module for creating environment-specific AWS Virtual Private Clouds.

## Features

- Configurable IPv4 CIDR block
- DNS support
- DNS hostnames
- Environment validation
- Standard resource tagging
- Reusable outputs

## Usage

```hcl
module "vpc" {
  source = "../../modules/vpc"

  environment = "dev"
  vpc_cidr    = "10.10.0.0/16"
}
```

## Inputs

| Variable | Type | Required |
|---|---|---|
| project_name | string | No |
| environment | string | Yes |
| vpc_cidr | string | Yes |
| enable_dns_support | bool | No |
| enable_dns_hostnames | bool | No |
| tags | map(string) | No |

## Outputs

- vpc_id
- vpc_arn
- vpc_cidr_block
- default_route_table_id
- default_security_group_id

## Supported Environments

- DEV
- QA
- PROD

This module is designed to be consumed by environment-specific Terraform root configurations.
