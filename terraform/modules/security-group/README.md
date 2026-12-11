# Terraform Security Group Module

## Overview

Reusable Terraform module for creating AWS security groups with independently managed ingress and egress rules.

## Features

- Environment-specific security groups
- Dynamic ingress and egress rules using for_each
- IPv4 CIDR-based access control
- Security group references
- Port and protocol validation
- Restricted unrestricted-public ingress
- Deny-by-default configuration
- Standard resource tagging
- Independent security group rule management
- Create-before-destroy lifecycle configuration

## Usage

```hcl
module "application_sg" {
  source = "../../modules/security-group"

  environment = "dev"
  name        = "application"
  vpc_id      = module.vpc.vpc_id

  ingress_rules = {
    application = {
      description = "Trusted application access"
      ip_protocol = "tcp"
      from_port   = 8080
      to_port     = 8080
      cidr_ipv4   = var.admin_cidr
    }
  }

  egress_rules = {
    https = {
      description = "Outbound HTTPS"
      ip_protocol = "tcp"
      from_port   = 443
      to_port     = 443
      cidr_ipv4   = "0.0.0.0/0"
    }
  }
}
```

## Inputs

| Variable | Type | Required |
|---|---|---|
| project_name | string | No |
| environment | string | Yes |
| name | string | Yes |
| description | string | No |
| vpc_id | string | Yes |
| ingress_rules | map(object) | No |
| egress_rules | map(object) | No |
| tags | map(string) | No |

## Outputs

- security_group_id
- security_group_arn
- security_group_name
- vpc_id
- ingress_rule_ids
- egress_rule_ids

## Security Policies

- SSH access must be restricted to authorized networks.
- Unrestricted IPv4 ingress is permitted only for individual HTTP and HTTPS ports.
- Production application traffic should originate from the ALB security group.
- Monitoring ports must not be publicly exposed.
- Ingress and egress permissions must be explicitly configured.
- Security group rules should follow the principle of least privilege.

## Dependencies

The module requires an existing AWS VPC.

## Limitations

The current implementation supports IPv4 CIDRs, security group references, TCP, UDP and all-protocol rules. IPv6, ICMP and prefix-list rules are not implemented.

CIDR validation does not guarantee that a network is sufficiently restricted. Environment-specific security policies must also be reviewed before deployment.

## Supported Environments

- DEV
- QA
- PROD
