# Environment Configuration Management

## Overview

The project uses independent Terraform root configurations for DEV, QA and PROD while sharing reusable infrastructure modules.

## Configuration Files

- variables.tf: Input declarations and validation.
- locals.tf: Derived environment configuration.
- terraform.tfvars.example: Version-controlled configuration template.
- terraform.tfvars: Local environment configuration excluded from Git.
- config/environments.json: Non-secret deployment metadata for automation.

## Environment Isolation

Each environment uses a separate VPC, IAM instance role and Terraform state key.

The configured VPC ranges are:

- DEV: 10.10.0.0/16
- QA: 10.20.0.0/16
- PROD: 10.30.0.0/16

## AMI Management

The project supports dynamic Ubuntu 24.04 AMD64 AMI discovery and explicit AMI pinning.

The same tested AMI should be promoted across environments to improve infrastructure reproducibility.

AMI updates require validation before production adoption.

## Configuration Validation

Terraform variable validation restricts unsupported regions, instance types, network ranges, volume sizes and malformed AMI identifiers.

Automated Python checks validate environment metadata, required configuration files and infrastructure plan consistency.

## Jenkins Integration

Jenkins will consume environment metadata to select the correct Terraform directory, backend configuration, Ansible inventory and deployment strategy.

Production approval must be enforced by the deployment pipeline and appropriate access controls.

## Security

AWS credentials, private keys, local Terraform variable files, state files and saved plans must not be committed to Git.

## Production Readiness

Production instance capacity remains disabled until networking, initialization, release management and deployment prerequisites are verified.

## Current Limitations

Configuration validation has been performed at the planning level. Runtime isolation, application availability and deployment enforcement require live testing.
