# Centralized Monitoring Infrastructure

## Overview

Dedicated AWS EC2 infrastructure for centralized monitoring
of DEV, QA and PROD environments.

## Infrastructure

- VPC: 10.40.0.0/16
- Public subnet: 10.40.1.0/24
- Availability zone: ap-south-1a
- EC2 instance: t3.small
- Operating system: Ubuntu 24.04 LTS
- Root volume: 20 GiB gp3
- Remote administration: AWS Systems Manager
- Container runtime: Docker and Docker Compose

## Monitoring Services

| Service | Port |
|---|---|
| Prometheus | 9090 |
| Grafana | 3000 |
| Node Exporter | 9100 |
| Blackbox Exporter | 9115 |
| Alertmanager | 9093 |

## Security

- No inbound security group rules on monitoring EC2.
- Administrative access through AWS SSM.
- Restricted outbound monitoring traffic.
- Private VPC peering connectivity planned.
- Separate Terraform remote state.

## Terraform State

monitoring/terraform.tfstate

## Deployment

Run the following commands from the project root:

    bash scripts/terraform-init.sh monitoring
    terraform -chdir=terraform/environments/monitoring plan

Review the plan before applying.

## Status

Infrastructure configuration prepared.
Monitoring services and VPC peering are implemented
in subsequent phases.
