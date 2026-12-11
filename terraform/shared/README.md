# Shared Infrastructure

## Overview

This Terraform root configuration manages infrastructure shared across the DEV, QA and PROD environments.

## Resources

- Private Amazon ECR repository
- Immutable image tags
- AES256 encryption
- Scan-on-push configuration
- Untagged image lifecycle policy

## Architecture

The CI pipeline builds and scans the application image once and publishes it to the shared ECR repository.

The same approved image digest is promoted across DEV, QA and PROD.

## Initialization

```bash
terraform init
terraform fmt
terraform validate
terraform plan
```

## Remote State

State is stored in the existing S3 backend using the shared/terraform.tfstate key.

Native S3 state locking is enabled.

## Outputs

- ECR repository name
- ECR repository ARN
- ECR repository URL
- Registry authentication endpoint
- Image immutability configuration
- Encryption configuration

## Security

Application EC2 instances receive repository-specific image pull permissions through IAM instance profiles.

AWS credentials must not be stored in Terraform files.

Tagged release images must be retained while they are deployed or required for rollback.

## Deployment

Infrastructure changes must be reviewed before applying them.

Do not delete the shared registry while any environment depends on its images.
