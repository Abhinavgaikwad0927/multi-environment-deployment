# Terraform Internet Gateway Module

## Overview

Reusable Terraform module for creating and attaching an AWS Internet Gateway to an environment-specific VPC.

## Features

- Automatic VPC attachment
- Environment validation
- VPC ID format validation
- Standard resource tagging
- Reusable module outputs
- Support for DEV, QA and PROD environments

## Usage

```hcl
module "igw" {
  source = "../../modules/internet-gateway"

  environment = "dev"
  vpc_id      = module.vpc.vpc_id
}
```

## Inputs

| Variable | Type | Required |
|---|---|---|
| project_name | string | No |
| environment | string | Yes |
| vpc_id | string | Yes |
| tags | map(string) | No |

## Outputs

- internet_gateway_id
- internet_gateway_arn
- vpc_id

## Dependencies

The module requires an existing AWS VPC.

The VPC ID is provided by the reusable VPC module.

## Networking Requirements

Creating and attaching an Internet Gateway does not automatically provide internet access to resources.

Public IPv4 connectivity also requires:

- Appropriate route table configuration
- Subnet association
- Public IPv4 address
- Appropriate security group rules
- Appropriate network ACL rules

## Security Considerations

Internet Gateway attachment does not automatically expose private subnets or EC2 instances to the internet.

Network access is controlled through routing, public addressing, security groups and network ACLs.

## Supported Environments

- DEV
- QA
- PROD
