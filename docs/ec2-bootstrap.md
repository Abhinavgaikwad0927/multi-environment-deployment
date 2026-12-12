# EC2 Initialization and Application Bootstrap

## Overview

EC2 instances are initialized automatically using Terraform user data and cloud-init.

Common initialization logic is shared across DEV, QA and PROD to reduce duplication.

## Runtime Initialization

The common bootstrap script installs Docker, AWS CLI v2, Python 3, jq, curl and required system packages.

It enables Docker, configures the SSM Agent, verifies AWS identity and creates application directories.

## DEV and QA

DEV and QA initialize runtime dependencies and wait for application deployment through Jenkins.

Application images are not automatically deployed during initial provisioning.

## Production

Production instances initialize runtime dependencies, retrieve approved release metadata from AWS Systems Manager Parameter Store, authenticate with Amazon ECR and pull the application image using its immutable digest.

The application starts as a Docker container on port 8080 with resource limits and security restrictions.

Application health is verified before recording deployment metadata.

## Release Metadata

The production release parameter is stored at:

/multi-environment-deployment/prod/release

The parameter contains the environment, application version, image digest, Jenkins build number and Git commit.

Only authorized release automation should publish approved release information.

## Logging and Troubleshooting

Initialization logs are available at:

- /var/log/cloud-init-output.log
- /var/log/application-bootstrap.log

Readiness markers and deployment metadata are stored under:

/var/lib/deployment-app/

## Security

Instance IAM roles are used instead of static AWS credentials.

Production instances do not require public IP addresses or inbound SSH access.

Docker authentication uses a temporary configuration directory.

## Validation

Bootstrap scripts are checked using Bash syntax validation, ShellCheck, EC2 user-data size checks and Terraform plan contract tests.

## Current Limitations

Production capacity remains disabled.

Live initialization, SSM connectivity, release retrieval, image pulling, application health and Auto Scaling recovery require testing after infrastructure provisioning.

Production release updates must be coordinated with instance replacement and rollback workflows to avoid inconsistent application versions across the Auto Scaling Group.
