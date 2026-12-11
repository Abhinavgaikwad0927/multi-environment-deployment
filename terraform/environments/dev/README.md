# DEV Environment Infrastructure

## Overview

The DEV environment provides isolated AWS infrastructure for application development and automated deployment testing.

## Infrastructure

- Dedicated VPC: 10.10.0.0/16
- Public subnet: 10.10.1.0/24
- Internet Gateway
- Public route table
- Restricted application security group
- Ubuntu 24.04 EC2 instance
- Encrypted gp3 EBS storage
- IAM instance profile with ECR pull and SSM permissions

## Terraform Modules

The environment integrates seven reusable modules: VPC, Subnet, Internet Gateway, Route Table, Security Group, IAM and EC2.

## Initialization

```bash
terraform init
terraform fmt
terraform validate
terraform plan
```

## State Management

Terraform state is stored in the shared S3 state bucket using the dev/terraform.tfstate key.

Native S3 state locking is enabled.

## Security

- IMDSv2 is mandatory.
- Root EBS storage is encrypted.
- SSH is disabled by default.
- Application access is restricted to an authorized IPv4 address.
- AWS credentials are not stored in the repository.
- EC2 uses an IAM instance profile for ECR access.

## Deployment

Application configuration and Docker deployment will be managed through Ansible and Jenkins.

The application endpoint becomes available after successful application deployment.

## Limitations

This environment uses a single EC2 instance in one Availability Zone. It is not designed for production high availability.

Public IPv4 addresses, EC2 instances and EBS storage may incur AWS charges.
