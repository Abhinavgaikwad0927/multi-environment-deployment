# Terraform Auto Scaling Group Module

## Overview

Reusable Terraform module for provisioning EC2 Launch Templates, multi-Availability Zone Auto Scaling Groups and CPU-based target tracking scaling policies.

## Features

- Dynamic Ubuntu 24.04 LTS AMI discovery
- Optional custom AMI selection
- Versioned EC2 Launch Templates
- Configurable EC2 instance types
- Private subnet deployment
- IAM instance profile integration
- Security group integration
- Encrypted EBS root volumes
- IMDSv2 enforcement
- Automatic instance initialization using user data
- Configurable minimum, desired and maximum capacity
- ALB target group integration
- ELB health checks
- Automatic unhealthy instance replacement
- Configurable health check grace period
- CPU target tracking scaling
- CloudWatch Auto Scaling metrics
- Rolling instance refresh
- Supported infrastructure refresh rollback
- Standard resource tagging

## Usage

```hcl
module "autoscaling" {
  source = "../../modules/autoscaling"

  environment = "prod"

  subnet_ids = values(
    module.subnet.private_subnet_ids
  )

  security_group_ids = [
    module.app_sg.security_group_id
  ]

  iam_instance_profile_name = module.iam.instance_profile_name

  target_group_arns = [
    module.alb.target_group_arn
  ]

  instance_type = "t3.small"

  min_size         = 2
  desired_capacity = 2
  max_size         = 4

  cpu_target_value = 60

  user_data = file("${path.module}/user-data.sh")
}
```

## Inputs

| Variable | Default |
|---|---|
| project_name | multi-environment-deployment |
| environment | Required |
| ami_id | null |
| instance_type | t3.small |
| subnet_ids | Required |
| security_group_ids | Required |
| iam_instance_profile_name | Required |
| target_group_arns | Required |
| key_name | null |
| min_size | 2 |
| desired_capacity | 2 |
| max_size | 4 |
| root_volume_size | 20 |
| root_volume_type | gp3 |
| kms_key_arn | null |
| enable_detailed_monitoring | false |
| health_check_grace_period | 300 |
| default_instance_warmup | 300 |
| enable_cpu_scaling | true |
| cpu_target_value | 60 |
| enable_instance_refresh | true |
| min_healthy_percentage | 100 |
| max_healthy_percentage | 150 |
| user_data | Required |
| tags | Empty map |

## Outputs

- autoscaling_group_id
- autoscaling_group_name
- autoscaling_group_arn
- launch_template_id
- launch_template_name
- launch_template_latest_version
- ami_id
- instance_type
- min_size
- desired_capacity
- max_size
- target_group_arns
- subnet_ids
- cpu_scaling_policy_arn
- cpu_scaling_enabled
- cpu_target_value
- instance_refresh_enabled

## Scaling Strategy

The default target tracking policy attempts to maintain average ASG CPU utilization at 60 percent.

The ASG maintains capacity within the configured minimum and maximum limits during normal scaling operations.

Terraform ignores subsequent desired capacity changes to avoid interfering with automatic scaling.

## Health Checks

ELB health checks allow the ASG to consider application target health when replacing unhealthy instances.

The default health check grace period is 300 seconds.

## Instance Refresh

Launch Template changes can initiate a rolling instance refresh.

The default refresh configuration attempts to maintain 100 percent healthy capacity while allowing temporary capacity up to 150 percent.

Actual availability depends on available capacity, quotas, application initialization and health check success.

## Security

- Public IP assignment is disabled.
- Root EBS encryption is enabled.
- IMDSv2 is required.
- AWS authentication uses an IAM instance profile.
- SSH key configuration is optional.
- Application access should be restricted to the ALB security group.

## Application Initialization

The caller must provide an initialization script.

Replacement instances must retrieve the approved application release, pull the corresponding immutable image digest and start the application automatically.

The planned deployment architecture uses SSM Parameter Store for approved release metadata.

## Limitations

- Distinct subnet IDs are validated, but their Availability Zones must be verified during integration.
- Dynamic AMI discovery can introduce unplanned AMI updates.
- User data must be tested independently.
- Private instances require appropriate network connectivity.
- Application release management is implemented outside this module.
- Desired capacity outputs may not represent live capacity until Terraform state is refreshed.
- AWS infrastructure and monitoring resources may incur charges.

## Environment Strategy

DEV and QA use standalone EC2 instances.

PROD uses an Application Load Balancer and Auto Scaling Group across multiple Availability Zones.
