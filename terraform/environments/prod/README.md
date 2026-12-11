# Production Environment Infrastructure

## Overview

The production environment implements a multi-Availability Zone infrastructure design using an Application Load Balancer and Auto Scaling Group.

## Network Architecture

- VPC: 10.30.0.0/16
- Public subnet 1: 10.30.1.0/24
- Public subnet 2: 10.30.2.0/24
- Private subnet 1: 10.30.11.0/24
- Private subnet 2: 10.30.12.0/24
- Availability Zones: ap-south-1a and ap-south-1b

## Compute Architecture

- Ubuntu 24.04 LTS
- EC2 t3.small instances
- Encrypted 20 GiB gp3 storage
- IMDSv2 enforcement
- Private EC2 instances
- Auto Scaling launch template
- Target capacity of two to four instances

## Load Balancing

The internet-facing Application Load Balancer distributes application traffic to private EC2 instances on port 8080.

The target group uses the /health endpoint for health verification.

HTTPS can be enabled using an ACM certificate.

## Security

- No public IP addresses on application instances
- No inbound SSH access
- Application traffic restricted to the ALB security group
- IAM-based ECR authentication
- Systems Manager remote administration
- Separate production Terraform state

## Deployment Strategy

Production deployments require successful DEV and QA validation followed by an approval gate.

The approved immutable image digest must be deployed consistently across production instances.

## Initialization

```bash
terraform init
terraform fmt
terraform validate
terraform plan
```

## Current Implementation Status

Production instance capacity remains disabled until NAT connectivity, instance initialization and release management are completed.

The current user-data script is a placeholder and must not be used for live production instances.

## Remote State

State is stored using the prod/terraform.tfstate key in the existing S3 backend.

Native S3 state locking is enabled.

## Cost Considerations

Application Load Balancers, EC2 instances, NAT Gateways, public IPv4 addresses and storage may incur charges.

Infrastructure must be reviewed before provisioning.

## Limitations

This is a production-style demonstration architecture. Runtime high availability, automatic recovery, scaling, rollback and deployment security must be validated before claiming production readiness.
