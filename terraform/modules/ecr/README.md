# Terraform ECR Module

## Overview

Reusable Terraform module for provisioning a private Amazon Elastic Container Registry repository shared across DEV, QA and PROD environments.

## Features

- Private container image repository
- Immutable image tags
- Configurable scan-on-push setting
- AES256 or KMS encryption
- Optional customer-managed KMS key
- Automatic untagged image cleanup
- Tagged release image retention
- Terraform deletion protection
- Nonempty repository deletion protection
- Standard resource tagging
- Outputs for Jenkins, IAM and Ansible
- Digest-based application deployment support

## Usage

```hcl
module "ecr" {
  source = "../modules/ecr"

  repository_name = "multi-environment-deployment-app"

  scan_on_push    = true
  encryption_type = "AES256"

  enable_lifecycle_policy       = true
  untagged_image_retention_days = 7
}
```

## Inputs

| Variable | Type | Default |
|---|---|---|
| project_name | string | multi-environment-deployment |
| repository_name | string | multi-environment-deployment-app |
| scan_on_push | bool | true |
| encryption_type | string | AES256 |
| kms_key_arn | string | null |
| enable_lifecycle_policy | bool | true |
| untagged_image_retention_days | number | 7 |
| tags | map(string) | Empty map |

## Outputs

- repository_name
- repository_arn
- repository_url
- registry_id
- registry_url
- image_tag_mutability
- scan_on_push_enabled
- encryption_type
- lifecycle_policy_enabled

## Image Versioning

Application images use unique immutable version, build and Git commit tags.

Deployments reference the approved image digest to ensure that the same image is promoted across environments.

The latest tag is not used.

## Security

- Images are encrypted at rest.
- Repository scan-on-push is enabled by default.
- Jenkins performs Trivy vulnerability scanning before pushing images.
- Application instances receive repository-specific pull permissions.
- Jenkins push permissions are managed separately.
- Permanent AWS credentials must not be stored in application containers.

## Lifecycle Policy

Untagged images older than the configured retention period are eligible for automatic expiration.

Tagged release images are retained to support deployment history and rollback.

Release cleanup must consider active deployments and rollback requirements.

## Deletion Protection

Terraform prevent_destroy is enabled.

Force deletion of nonempty repositories is disabled.

These settings do not prevent all image deletion operations or deletion through other authorized interfaces.

## Architecture

The repository is provisioned in the shared Terraform configuration.

DEV, QA and PROD maintain independent Terraform states and IAM roles while consuming images from the shared repository.

## Limitations

ECR scanning does not automatically block deployments.

Tagged images require controlled cleanup to avoid unnecessary storage costs.

Registry-level scanning configuration and IAM authorization must be verified after provisioning.

## Supported Environments

- DEV
- QA
- PROD
