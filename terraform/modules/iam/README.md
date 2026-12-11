# Terraform IAM Module

## Overview

Reusable Terraform module for creating environment-specific IAM roles and instance profiles for AWS EC2 application servers.

## Features

- EC2 service trust policy
- Environment-specific IAM roles
- Custom repository-scoped ECR pull permissions
- Optional Systems Manager permissions
- Optional CloudWatch agent permissions
- Optional permissions boundary
- IAM instance profile integration
- Standard resource tagging
- Temporary AWS credentials
- No hardcoded access keys

## Usage

```hcl
module "iam" {
  source = "../../modules/iam"

  environment = "dev"
  name        = "application"

  ecr_repository_arns = [
    var.ecr_repository_arn
  ]

  enable_ssm        = true
  enable_cloudwatch = false
}
```

## EC2 Integration

```hcl
iam_instance_profile = module.iam.instance_profile_name
```

## Inputs

| Variable | Type | Default |
|---|---|---|
| project_name | string | multi-environment-deployment |
| environment | string | Required |
| name | string | application |
| ecr_repository_arns | list(string) | Empty list |
| enable_ssm | bool | true |
| enable_cloudwatch | bool | false |
| permissions_boundary_arn | string | null |
| tags | map(string) | Empty map |

## Outputs

- role_name
- role_arn
- role_unique_id
- instance_profile_name
- instance_profile_arn
- ecr_pull_policy_arn
- ssm_enabled
- cloudwatch_enabled
- allowed_ecr_repository_arns

## Security Policies

Application instances receive repository-specific ECR pull permissions.

Application roles do not receive ECR push, image deletion, Terraform state access, infrastructure provisioning or IAM administration permissions.

EC2 obtains temporary credentials through an IAM instance profile.

The ECR authorization token action requires wildcard resource scope because it does not support repository-level restrictions.

## Managed Policies

- AmazonSSMManagedInstanceCore
- CloudWatchAgentServerPolicy

Both policy attachments are configurable.

## Dependencies

The module accepts ECR repository ARNs as inputs.

Its instance profile output is consumed by the EC2 and Auto Scaling modules.

## Limitations

Systems Manager and CloudWatch functionality require appropriate agents, network connectivity and service configuration.

AWS-managed policies may contain permissions beyond the application's immediate requirements.

Jenkins deployment and infrastructure provisioning permissions are managed separately.

The shared ECR repository does not provide image-version-level environment isolation.

## Supported Environments

- DEV
- QA
- PROD
