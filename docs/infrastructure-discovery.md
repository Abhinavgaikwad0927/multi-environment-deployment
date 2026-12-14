# Infrastructure Discovery

Infrastructure discovery identifies deployment servers
using Terraform outputs and AWS CLI.

## Environment Configuration

- DEV: One EC2 instance
- QA: One EC2 instance
- PROD: Two private EC2 instances across two availability zones

## Discovery Process

1. Read instance_ids from Terraform outputs.
2. Verify the AWS account and region.
3. Retrieve EC2 instance details.
4. Verify VPC, environment tags and instance status.
5. Generate Ansible inventory for SSM connectivity.

## Usage

    python3 scripts/discover-infrastructure.py dev
    python3 scripts/discover-infrastructure.py qa
    python3 scripts/discover-infrastructure.py prod

Infrastructure must be provisioned before running discovery.
