# Dynamic Infrastructure Discovery

## Overview

The project uses standardized Terraform root outputs to integrate AWS infrastructure with Jenkins and Ansible automation.

Infrastructure identifiers are discovered dynamically instead of being hardcoded in deployment scripts.

## Output Contracts

Each environment exposes a deployment_metadata output containing environment information, network identifiers, compute configuration, IAM details, application endpoints and deployment strategy.

The shared Terraform root exposes registry_metadata containing the ECR repository URL, ARN and registry configuration.

Both output contracts use schema version 1.

## Discovery Modes

### Plan Mode

Plan mode reads saved Terraform plans and exposes known values and unresolved attributes.

It is intended for infrastructure validation before provisioning.

### Live Mode

Live mode retrieves applied Terraform outputs and queries AWS APIs to discover running instances.

It verifies the AWS account, VPC, project tags, environment tags and shared registry configuration.

## Production Discovery

Production uses an Auto Scaling Group.

Current instances are discovered using the AWS Auto Scaling and EC2 APIs rather than static IP addresses.

Only healthy, InService ASG members that are running are included.

## Ansible Integration

Ansible inventory data is generated dynamically using EC2 instance IDs.

AWS Systems Manager is the intended management transport.

SSM connectivity, transfer bucket configuration, controller dependencies and inventory adapter integration will be implemented during the Ansible automation phase.

## Jenkins Integration

Jenkins will consume the discovery JSON to retrieve deployment endpoints, ECR repository details and environment-specific deployment strategies.

Production deployment requires an independently enforced approval gate.

## Security

Discovery requires authorized read access to Terraform state and AWS APIs.

Generated infrastructure metadata must not be unnecessarily published or committed to Git.

## Current Limitations

Terraform output contracts are validated through saved plans.

Live infrastructure discovery, SSM connectivity, target health and deployment readiness require verification after provisioning.
