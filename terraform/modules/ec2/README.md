# Terraform EC2 Module

## Overview

Reusable Terraform module for provisioning secure, environment-specific AWS EC2 application servers.

## Features

- Dynamic Ubuntu 24.04 LTS AMI discovery
- Optional custom AMI selection
- Configurable EC2 instance type
- Public and private subnet deployment
- Security group integration
- IAM instance profile integration
- Optional SSH key pair
- Encrypted gp3 root EBS volumes
- IMDSv2 enforcement
- Optional detailed CloudWatch monitoring
- Optional termination protection
- Optional user data
- Standard resource tagging
- Production public IP restriction
- Outputs for deployment automation

## Usage

```hcl
module "ec2" {
  source = "../../modules/ec2"

  environment   = "dev"
  instance_type = "t3.micro"

  subnet_id = module.subnet.public_subnet_ids["public-1"]

  security_group_ids = [
    module.application_sg.security_group_id
  ]

  associate_public_ip_address = true

  key_name             = var.key_name
  iam_instance_profile = module.iam.instance_profile_name

  root_volume_size = 10

  depends_on = [
    module.route_table
  ]
}
```

## Inputs

| Variable | Type | Default |
|---|---|---|
| project_name | string | multi-environment-deployment |
| environment | string | Required |
| name | string | application |
| instance_type | string | t3.micro |
| ami_id | string | null |
| subnet_id | string | Required |
| security_group_ids | list(string) | Required |
| associate_public_ip_address | bool | false |
| key_name | string | null |
| iam_instance_profile | string | null |
| root_volume_size | number | 10 |
| kms_key_id | string | null |
| enable_detailed_monitoring | bool | false |
| enable_termination_protection | bool | false |
| user_data | string | null |
| user_data_replace_on_change | bool | false |
| tags | map(string) | Empty map |

## Outputs

- instance_id
- instance_arn
- instance_name
- instance_type
- public_ip
- private_ip
- public_dns
- private_dns
- availability_zone
- subnet_id
- security_group_ids
- ami_id
- root_volume_id
- instance_state
- iam_instance_profile

## Security

- IMDSv2 is required.
- Root EBS encryption is enabled.
- Public IPv4 assignment is disabled by default.
- Production instances cannot receive public IPv4 addresses through this module.
- IAM roles should be used instead of static AWS credentials.
- SSH access must be restricted through security groups.

## Configuration Management

Terraform provisions infrastructure. Ansible installs Docker, AWS CLI, application dependencies and monitoring services.

## AMI Management

The default AMI lookup selects the latest official Ubuntu 24.04 LTS AMD64 image.

A tested AMI ID should be pinned for predictable deployments.

## Limitations

The default AMI lookup supports x86-64 architecture. ARM-based instance types require a compatible custom AMI.

Root volumes are deleted when instances are terminated. Persistent application data requires a separate storage strategy.

The production Auto Scaling Group will be managed through a dedicated module.

## Supported Environments

- DEV
- QA
- PROD
