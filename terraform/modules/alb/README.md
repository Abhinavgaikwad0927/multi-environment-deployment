# Terraform Application Load Balancer Module

## Overview

Reusable Terraform module for provisioning an AWS Application Load Balancer with application target groups, HTTP listeners, optional HTTPS support and configurable health checks.

## Features

- Internet-facing or internal Application Load Balancer
- Multi-Availability Zone subnet integration
- Security group integration
- IPv4 addressing
- HTTP listener
- Optional HTTPS listener
- Automatic HTTP-to-HTTPS redirection
- ACM certificate integration
- Configurable TLS security policy
- Instance-based target group
- Round-robin load balancing
- Configurable application health checks
- Configurable deregistration delay
- Optional deletion protection
- Auto Scaling Group integration
- Standard resource tagging
- Dynamic DNS and application URL outputs

## Usage

```hcl
module "alb" {
  source = "../../modules/alb"

  environment = "prod"

  vpc_id = module.vpc.vpc_id

  subnet_ids = values(
    module.subnet.public_subnet_ids
  )

  security_group_ids = [
    module.alb_sg.security_group_id
  ]

  target_port       = 8080
  health_check_path = "/health"

  enable_https = false

  depends_on = [
    module.route_table
  ]
}
```

## Inputs

| Variable | Default |
|---|---|
| project_name | multi-environment-deployment |
| environment | Required |
| vpc_id | Required |
| subnet_ids | Required |
| security_group_ids | Required |
| internal | false |
| target_port | 8080 |
| health_check_path | /health |
| health_check_interval | 30 |
| health_check_timeout | 5 |
| healthy_threshold | 2 |
| unhealthy_threshold | 3 |
| health_check_matcher | 200 |
| deregistration_delay | 30 |
| idle_timeout | 60 |
| enable_deletion_protection | false |
| enable_https | false |
| certificate_arn | null |
| ssl_policy | ELBSecurityPolicy-TLS13-1-2-2021-06 |
| tags | Empty map |

## Outputs

- alb_id
- alb_arn
- alb_name
- alb_dns_name
- alb_zone_id
- target_group_arn
- target_group_name
- http_listener_arn
- https_listener_arn
- application_http_url
- https_enabled
- security_group_ids
- subnet_ids
- target_port

## Health Checks

The target group performs HTTP health checks against the application endpoint on the configured target port.

The default health check path is /health.

The expected response is HTTP status code 200.

## Security

The internet-facing ALB is deployed across public subnets.

Production application instances are deployed in private subnets.

Application security groups should allow traffic on the application port from the ALB security group rather than directly from the internet.

HTTPS requires an appropriate ACM certificate and matching domain name.

## Auto Scaling Integration

The target group ARN is passed to the Auto Scaling Group module.

The Auto Scaling Group handles instance registration and deregistration.

Individual target group attachments are not managed by this module.

## Limitations

- At least two subnets in different Availability Zones are required.
- The module validates distinct subnet IDs but does not independently verify their Availability Zones.
- HTTP-only mode is intended for demonstration purposes.
- ALB access logging and AWS WAF are not implemented in this initial version.
- Backend connections use HTTP.
- Load balancer and related AWS resources may incur charges.

## Environment Strategy

DEV and QA use standalone application instances.

PROD uses an Application Load Balancer and Auto Scaling Group across multiple Availability Zones.
