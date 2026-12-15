# Multi-Environment Deployment Automation

An end-to-end AWS DevOps automation project implementing infrastructure as code, containerized application delivery, multi-environment CI/CD, production approval, rollback, centralized observability and on-demand infrastructure lifecycle management.

![AWS](https://img.shields.io/badge/AWS-Cloud-FF9900?logo=amazonwebservices&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-IaC-844FBA?logo=terraform&logoColor=white)
![Jenkins](https://img.shields.io/badge/Jenkins-CI%2FCD-D24939?logo=jenkins&logoColor=white)
![Ansible](https://img.shields.io/badge/Ansible-Automation-EE0000?logo=ansible&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Containers-2496ED?logo=docker&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-Monitoring-E6522C?logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-Observability-F46800?logo=grafana&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-Ubuntu-E95420?logo=ubuntu&logoColor=white)

## Project Overview

This project addresses the challenges of manual infrastructure provisioning, inconsistent application deployments, environment configuration differences and limited operational visibility.

It provides an automated deployment platform for three isolated application environments:

- **DEV:** Development and initial application validation.
- **QA:** Quality assurance and release verification.
- **PROD:** Production deployment with manual approval and multi-AZ infrastructure.

A dedicated monitoring environment provides centralized infrastructure metrics, application availability monitoring and alert management.

The infrastructure can be provisioned, updated or destroyed through parameterized Jenkins pipelines.

## Key Achievements

| Metric | Result |
|---|---:|
| Application environments | 3 |
| Dedicated monitoring environments | 1 |
| Reusable Terraform modules | 10 |
| Jenkins pipelines | 3 |
| Lifecycle actions | 6 |
| Application instances | 4 |
| Prometheus targets in full deployment | 10 |
| Provisioned Grafana dashboards | 2 |
| Application-only DEV deployment | 56 seconds |
| Application-only ALL deployment | 2 min 19 sec |
| Complete deployment on existing infrastructure | 6 min 22 sec |
| Complete workload destruction | 4 min 26 sec |
| Terraform resources destroyed in final cleanup | 109 |

## AWS Infrastructure Architecture

```mermaid
flowchart TB
    USER["Application Users"]
    ADMIN["Administrator"]
    JENKINS["Jenkins Controller"]
    GIT["GitHub Repository"]
    ECR["Amazon ECR"]
    S3["S3 Remote State"]

    GIT --> JENKINS
    JENKINS -->|"Terraform"| S3
    JENKINS -->|"Publish Images"| ECR

    subgraph DEV["DEV VPC - 10.10.0.0/16"]
        D["Public Subnet - DEV EC2"]
    end

    subgraph QA["QA VPC - 10.20.0.0/16"]
        Q["Public Subnet - QA EC2"]
    end

    subgraph PROD["PROD VPC - 10.30.0.0/16"]
        ALB["Application Load Balancer"]
        NAT["NAT Gateway"]

        subgraph AZ1["Availability Zone 1"]
            P1["Private Subnet - PROD EC2"]
        end

        subgraph AZ2["Availability Zone 2"]
            P2["Private Subnet - PROD EC2"]
        end

        ALB --> P1
        ALB --> P2
        P1 --> NAT
        P2 --> NAT
    end

    subgraph MON["Monitoring VPC - 10.40.0.0/16"]
        PROM["Prometheus"]
        GRAF["Grafana"]
        BB["Blackbox Exporter"]
        ALERT["Alertmanager"]

        GRAF --> PROM
        PROM --> BB
        PROM --> ALERT
    end

    USER -->|"Restricted Access"| D
    USER -->|"Restricted Access"| Q
    USER --> ALB

    JENKINS -->|"Ansible via SSM"| D
    JENKINS -->|"Ansible via SSM"| Q
    JENKINS -->|"Ansible via SSM"| P1
    JENKINS -->|"Ansible via SSM"| P2

    D -->|"Image Pull"| ECR
    Q -->|"Image Pull"| ECR
    NAT -->|"Outbound Connectivity"| ECR

    PROM -.->|"Private Peering"| D
    PROM -.->|"Private Peering"| Q
    PROM -.->|"Private Peering"| P1
    PROM -.->|"Private Peering"| P2

    BB -.->|"Health Probes"| D
    BB -.->|"Health Probes"| Q
    BB -.->|"Health Probes"| P1
    BB -.->|"Health Probes"| P2

    ADMIN -->|"SSM Port Forwarding"| GRAF
    ADMIN -->|"SSM Port Forwarding"| PROM
    ADMIN -->|"SSM Port Forwarding"| ALERT
```

## Environment Configuration

| Component | DEV | QA | PROD | Monitoring |
|---|---|---|---|---|
| VPC CIDR | 10.10.0.0/16 | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 |
| EC2 instances | 1 | 1 | 2 | 1 |
| Instance placement | Public subnet | Public subnet | Private subnets | Public subnet |
| Availability Zones | 1 | 1 | 2 | 1 |
| Application Load Balancer | No | No | Yes | No |
| NAT Gateway | No | No | Yes | No |
| Production approval | No | No | Required | N/A |
| Deployment strategy | Single instance | Single instance | Sequential | Docker Compose |

Production application instances are isolated in private subnets and receive application traffic through the Application Load Balancer.

Monitoring traffic uses private VPC peering connections.

## Technology Stack

| Category | Technology |
|---|---|
| Cloud platform | AWS |
| Compute | Amazon EC2 |
| Networking | VPC, Subnets, Route Tables, IGW, NAT Gateway, VPC Peering |
| Load balancing | Application Load Balancer |
| Identity and access | AWS IAM |
| Infrastructure as Code | Terraform |
| Remote state | Amazon S3 |
| Configuration management | Ansible |
| CI/CD | Jenkins |
| Containerization | Docker, Docker Compose |
| Container registry | Amazon ECR |
| Remote administration | AWS Systems Manager |
| Application | HTML, CSS, JavaScript, Nginx |
| Metrics | Prometheus, Node Exporter |
| Availability monitoring | Blackbox Exporter |
| Visualization | Grafana |
| Alert management | Alertmanager |
| Automation scripting | Bash, Python |
| Operating system | Ubuntu Linux |
| Version control | Git, GitHub |

## Infrastructure as Code

Infrastructure is organized into independent Terraform configurations for bootstrap, shared resources, application environments and monitoring.

### Reusable Modules

| Module | Responsibility |
|---|---|
| vpc | Isolated virtual networks |
| subnet | Public and private subnets |
| internet-gateway | Public internet connectivity |
| nat-gateway | Private subnet outbound connectivity |
| route-table | Network routing |
| security-group | Network access control |
| ec2 | Application and monitoring instances |
| iam | IAM roles and instance profiles |
| ecr | Immutable container registry |
| alb | Production load balancing |

### Terraform State Management

- Encrypted S3 remote state.
- S3 bucket versioning.
- Native S3 state locking.
- Separate state keys for each environment.
- AWS account and region verification.
- Dynamic backend configuration.
- Shared infrastructure retained during workload destruction.

## Jenkins Pipeline Architecture

The project contains three Jenkins pipelines.

| Pipeline | Configuration | Responsibility |
|---|---|---|
| multi-environment-infrastructure | jenkins/infrastructure.Jenkinsfile | Infrastructure lifecycle orchestration |
| multi-environment-deployment | Jenkinsfile | Application CI/CD |
| multi-environment-rollback | jenkins/rollback.Jenkinsfile | Application release rollback |

The infrastructure pipeline acts as the primary entry point.

The application pipeline is triggered by the infrastructure pipeline rather than directly by a user.

Infrastructure and rollback operations share a lifecycle lock to prevent overlapping changes.

```mermaid
flowchart TD
    A["Infrastructure Pipeline"] --> B["Validate Parameters"]
    B --> C["AWS Account Verification"]
    C --> D{"Lifecycle Action"}

    D -->|"DEPLOY"| E["Parallel Terraform Provisioning"]
    E --> F["Parallel Ansible Configuration"]
    F --> G["Application CI/CD"]
    G --> H["Monitoring Reconciliation"]
    H --> I["Display Access Information"]

    D -->|"DEPLOY_APP"| G2["Application CI/CD Only"]
    D -->|"DEPLOY_INFRA"| E2["Provision and Configure Infrastructure"]
    D -->|"UPDATE_MONITORING"| M["Reconcile Monitoring"]
    D -->|"STATUS"| S["Inspect Infrastructure"]
    D -->|"DESTROY"| X["Review Destruction Plan"]
    X --> Y["Manual Approval"]
    Y --> Z["Destroy Selected Infrastructure"]

    I --> END["Release Lifecycle Lock"]
    G2 --> END
    E2 --> END
    M --> END
    S --> END
    Z --> END
```

## Application CI/CD Workflow

```mermaid
flowchart TD
    A["Checkout Source Code"]
    B["Build Docker Image"]
    C["Run Temporary Test Container"]
    D{"Smoke Tests Passed?"}
    E["Push Image to Amazon ECR"]
    F["Capture Immutable Image Digest"]
    G["Discover and Deploy DEV"]
    H["Verify DEV Health"]
    I["Discover and Deploy QA"]
    J["Verify QA Health"]
    K{"Production Approval"}
    L["Deploy PROD Instances Sequentially"]
    M["Verify Application and ALB Health"]
    N["Deployment Successful"]
    X["Stop Deployment"]
    Y["Stop Production Promotion"]

    A --> B --> C --> D
    D -->|"Yes"| E
    D -->|"No"| X
    E --> F --> G --> H --> I --> J --> K
    K -->|"Approved"| L --> M --> N
    K -->|"Rejected or Timeout"| Y
```

The diagram represents an ALL-environment release.

Selective deployments execute only the stages required for the selected environment.

### Immutable Release Promotion

A Docker image is built and validated before publication to Amazon ECR.

The pipeline captures its immutable image digest and promotes that same digest across the selected environments.

This avoids rebuilding separate images for DEV, QA and PROD.

Application release metadata includes:

- Application version.
- Jenkins build number.
- Git commit identifier.
- Deployment environment.
- Cloud provider and region.
- Deployment timestamp.

## Parameterized Infrastructure Lifecycle

### Supported Actions

| Action | Description |
|---|---|
| STATUS | Inspect selected infrastructure |
| DEPLOY | Provision, configure and deploy applications; reconcile monitoring when applicable |
| DEPLOY_APP | Deploy applications to existing infrastructure without provisioning or monitoring setup |
| DEPLOY_INFRA | Provision and configure application infrastructure without application deployment |
| UPDATE_MONITORING | Provision or reconcile the monitoring environment |
| DESTROY | Destroy selected workload infrastructure after confirmation and approval |

### Pipeline Parameters

| Parameter | Supported Values |
|---|---|
| ACTION | STATUS, DEPLOY, DEPLOY_APP, DEPLOY_INFRA, UPDATE_MONITORING, DESTROY |
| TARGET_ENVIRONMENT | ALL, DEV, QA, PROD, MONITORING |
| APP_VERSION | Semantic version such as v1.3.0 |
| ENABLE_MONITORING | Boolean |
| DESTROY_CONFIRMATION | DESTROY for destructive operations |

Not every action supports every environment selection.

Use DEV, QA, PROD or ALL for application-only and infrastructure-only deployments. Use MONITORING for UPDATE_MONITORING.

Existing monitoring may be reconciled during complete deployments even when ENABLE_MONITORING is unchecked.

## Performance Optimization

The original complete deployment workflow executed infrastructure provisioning, server configuration, application deployment and monitoring reconciliation during each release.

The optimized workflow separates application releases from infrastructure operations.

Implemented optimizations:

- Application-only deployment action.
- Parallel Terraform provisioning across independent environments.
- Parallel Ansible server configuration.
- Parallel environment-level Node Exporter configuration.
- Per-build Terraform initialization caching.
- Conditional execution of infrastructure and monitoring stages.
- Docker build caching.

Production approval and sequential production deployment are retained.

### Recorded Benchmark Results

| Operation | Execution Time |
|---|---:|
| Application-only DEV | 56 seconds |
| Application-only ALL | 2 min 19 sec |
| Complete deployment ALL | 6 min 22 sec |
| Complete workload destruction | 4 min 26 sec |

The original complete deployment was reported to take approximately 10-15 minutes.

Application-only deployment reduces execution time by avoiding unnecessary infrastructure and monitoring operations.

These results were obtained in the project lab environment. Complete deployment benchmarks used existing infrastructure, not fresh provisioning. Different deployment scopes are not directly comparable.

## Ansible Configuration Management

Ansible automates server configuration, application deployment and monitoring installation.

| Playbook | Responsibility |
|---|---|
| ansible/configure.yml | Configure application servers |
| ansible/deploy.yml | Deploy immutable application images |
| ansible/node-exporter.yml | Configure infrastructure metrics collection |
| ansible/deploy-monitoring.yml | Deploy centralized monitoring |

Dynamic inventories are generated from Terraform outputs and AWS infrastructure discovery.

AWS Systems Manager is used for remote configuration instead of requiring public SSH access.

Application deployment includes container resource limits, restricted capabilities and health verification.

## Rollback Automation

The dedicated rollback pipeline restores an existing application release using its previously published ECR image digest.

```mermaid
flowchart LR
    A["Select Environment"]
    B["Provide Previous Image Digest"]
    C["Validate ECR Image"]
    D{"Production Environment?"}
    E["Manual Approval"]
    F["Ansible Rollback"]
    G["Health Verification"]

    A --> B --> C --> D
    D -->|"Yes"| E --> F
    D -->|"No"| F
    F --> G
```

Rollback parameters:

- TARGET_ENV
- IMAGE_DIGEST
- RELEASE_VERSION
- RELEASE_BUILD
- RELEASE_COMMIT

Production rollback requires manual approval.

Application rollback does not restore Terraform infrastructure or monitoring history.

## Monitoring and Observability

A dedicated monitoring environment hosts the monitoring stack using Docker Compose.

| Component | Responsibility |
|---|---|
| Prometheus | Metrics collection and alert evaluation |
| Node Exporter | CPU, memory, disk and network metrics |
| Blackbox Exporter | HTTP availability and response-time monitoring |
| Grafana | Infrastructure and application dashboards |
| Alertmanager | Alert grouping and management |

Monitoring targets are dynamically generated from active infrastructure.

Grafana dashboards and the Prometheus data source are automatically provisioned when the monitoring environment is recreated.

### Full Deployment Target Configuration

| Target | Count |
|---|---:|
| Prometheus | 1 |
| Node Exporter | 4 |
| Blackbox Exporter | 1 |
| Application HTTP probes | 4 |
| Total | 10 |

### Alerting Rules

| Alert | Condition |
|---|---|
| InstanceDown | Node Exporter scrape fails for one minute |
| HighCPUUsage | CPU utilization exceeds 80% for two minutes |
| ApplicationDown | Application health probe fails for one minute |

Alertmanager integration is demonstrated through its dashboard and synthetic alert testing.

External email and Slack notifications are outside the project scope.

### Secure Monitoring Access

Monitoring dashboards are not publicly exposed.

AWS Systems Manager port forwarding provides local access.

| Service | Local URL |
|---|---|
| Grafana | http://localhost:13000 |
| Prometheus | http://localhost:19090 |
| Prometheus Targets | http://localhost:19090/targets |
| Alertmanager | http://localhost:19093 |

The infrastructure pipeline prints the current monitoring instance ID and the required port-forwarding commands.

The corresponding SSM sessions must remain active while accessing the dashboards.

## Security Practices

- Private production application subnets.
- Restricted security group ingress.
- IAM roles and EC2 instance profiles.
- AWS account and region verification.
- Encrypted and versioned Terraform remote state.
- Terraform state locking.
- Shared Jenkins lifecycle locking.
- Jenkins-managed AWS and Grafana credentials.
- Immutable ECR image tags.
- Deployment using immutable image digests.
- AWS Systems Manager-based remote administration.
- Restricted Docker container capabilities.
- Manual production deployment approval.
- Explicit destruction confirmation.
- Manual destruction plan approval.
- Selective monitoring detachment safety checks.
- Sensitive and generated configuration excluded from Git.

## Repository Structure

```text
multi-environment-deployment/
├── app/
│   ├── Dockerfile
│   ├── index.html
│   ├── nginx.conf
│   └── entrypoint.sh
├── ansible/
│   ├── inventories/
│   ├── configure.yml
│   ├── deploy.yml
│   ├── node-exporter.yml
│   └── deploy-monitoring.yml
├── config/
│   └── environments.json
├── docs/
├── jenkins/
│   ├── infrastructure.Jenkinsfile
│   └── rollback.Jenkinsfile
├── monitoring/
│   ├── alertmanager/
│   ├── blackbox/
│   ├── grafana/
│   ├── prometheus/
│   └── docker-compose.yml
├── scripts/
│   ├── active-environments.sh
│   ├── configure-backend.py
│   ├── discover-infrastructure.py
│   ├── generate-inventory.py
│   ├── generate-prometheus-targets.py
│   ├── infrastructure-lifecycle.sh
│   ├── rollback.sh
│   ├── smoke-test.sh
│   └── terraform-init.sh
├── terraform/
│   ├── bootstrap/
│   ├── shared/
│   ├── environments/
│   │   ├── dev/
│   │   ├── qa/
│   │   ├── prod/
│   │   └── monitoring/
│   ├── modules/
│   └── scripts/
├── Jenkinsfile
├── .gitignore
└── README.md
```

## Getting Started

### Prerequisites

- AWS account with appropriate IAM permissions.
- AWS CLI and Session Manager plugin.
- Terraform 1.10 or later, below 2.0.
- Docker and Docker Compose.
- Jenkins with Pipeline and Lockable Resources plugins.
- Ansible with the amazon.aws collection.
- Python 3, Git and jq.
- At least two available Jenkins executors for parent and downstream pipelines.

### Clone the Repository

```bash
git clone https://github.com/Abhinavgaikwad0927/multi-environment-deployment.git

cd multi-environment-deployment
```

### Initial Configuration

1. Configure AWS authentication and account verification settings.
2. Review the environment registry in config/environments.json.
3. Prepare environment-specific Terraform variables using the supplied examples.
4. Bootstrap the S3 remote state backend.
5. Provision shared infrastructure, including Amazon ECR.
6. Configure the Ansible SSM transfer bucket and required IAM permissions.
7. Configure Jenkins credentials and protected local environment configuration.
8. Create the three Jenkins Pipeline from SCM jobs.
9. Create the Jenkins lockable resource named multi-env-aws-lifecycle.

The repository uses account-specific settings that must be adapted before deployment to another AWS account.

### Jenkins Credentials

Configure the following credential IDs:

| Credential ID | Type |
|---|---|
| aws_access_key_id | Secret text |
| aws_secret_access_key | Secret text |
| grafana_admin_password | Secret text |

Use appropriately restricted AWS credentials and a strong Grafana password.

Do not commit credentials, Terraform state files or private environment configuration.

### Complete Deployment

Run the multi-environment-infrastructure pipeline with:

```text
ACTION                = DEPLOY
TARGET_ENVIRONMENT    = ALL
APP_VERSION           = v1.3.0
ENABLE_MONITORING     = true
DESTROY_CONFIRMATION  =
```

Review infrastructure changes and approve production deployment when prompted.

### Application-Only Release

For an application update on existing infrastructure:

```text
ACTION                = DEPLOY_APP
TARGET_ENVIRONMENT    = ALL
APP_VERSION           = v1.3.0
ENABLE_MONITORING     = false
DESTROY_CONFIRMATION  =
```

Terraform provisioning and monitoring configuration are skipped.

The application pipeline still discovers infrastructure, builds and validates the release, deploys the image and verifies application health.

### Selective Environment Deployment

To deploy only DEV:

```text
ACTION                = DEPLOY
TARGET_ENVIRONMENT    = DEV
APP_VERSION           = v1.3.0
ENABLE_MONITORING     = true
DESTROY_CONFIRMATION  =
```

Other application environments are not redeployed.

Monitoring membership is reconciled when applicable.

### Complete Infrastructure Cleanup

After preserving any required screenshots and reviewing resource ownership, run:

```text
ACTION                = DESTROY
TARGET_ENVIRONMENT    = ALL
APP_VERSION           = v1.3.0
ENABLE_MONITORING     = true
DESTROY_CONFIRMATION  = DESTROY
```

Review and approve each destruction plan.

Destruction order:

1. Monitoring.
2. PROD.
3. QA.
4. DEV.

Shared ECR and S3 resources are retained for future deployments.

Retained storage may continue to incur AWS charges.

Destroying the monitoring environment removes locally stored historical metrics.

## Validation and Testing

The project has been exercised through:

- Terraform infrastructure provisioning.
- Docker image build and smoke testing.
- DEV, QA and PROD application deployment.
- Production approval and rejection workflows.
- Immutable image promotion.
- Application rollback.
- Production ALB target health verification.
- Private monitoring connectivity.
- Prometheus metrics collection.
- Grafana dashboard provisioning.
- Prometheus-to-Alertmanager alert delivery.
- Selective environment destruction.
- Application-only deployment benchmarks.
- Parallel complete deployment.
- Complete workload infrastructure destruction.

### Recorded Jenkins Builds

| Build | Operation | Result |
|---|---|---|
| Infrastructure #23 | Application-only ALL | SUCCESS |
| Application #28 | Application-only ALL CI/CD | SUCCESS |
| Infrastructure #24 | Complete deployment ALL | SUCCESS |
| Application #29 | Complete application deployment | SUCCESS |
| Infrastructure #25 | Complete infrastructure destruction | SUCCESS |

## Additional Documentation

- [Architecture](docs/architecture.md)
- [Remote Backend](docs/remote-backend.md)
- [EC2 Bootstrap](docs/ec2-bootstrap.md)
- [Configuration Management](docs/configuration-management.md)
- [Infrastructure Discovery](docs/infrastructure-discovery.md)
- [Deployment Guide](docs/deployment-guide.md)
- [Rollback Guide](docs/rollback-guide.md)
- [Troubleshooting](docs/troubleshooting.md)

## Project Limitations

This is an educational DevOps portfolio project demonstrating production-oriented engineering practices rather than a fully production-ready enterprise platform.

- Application instances are fixed rather than automatically scaled.
- The production NAT Gateway is a single point of failure.
- Monitoring uses a single EC2 instance.
- Sequential deployment does not guarantee zero downtime.
- Production approval is implemented within a single-user Jenkins lab.
- The demonstration ALB uses HTTP rather than production-grade HTTPS.
- Monitoring target updates require regeneration and synchronization.
- Historical monitoring data is not retained after infrastructure destruction.
- External alert notifications and advanced disaster recovery are outside scope.
- DEPLOY_INFRA and UPDATE_MONITORING require additional independent acceptance testing.
- Benchmark timings depend on infrastructure state, network conditions and approval delays.

## Future Enhancements

- Auto Scaling Groups and launch templates.
- HTTPS using AWS Certificate Manager.
- Short-lived AWS authentication.
- Automated image vulnerability enforcement.
- Blue-green or canary deployment.
- Highly available monitoring.
- External alert notification integration.
- Expanded automated integration testing.

## Author

**Abhinav Gaikwad**

- [GitHub](https://github.com/Abhinavgaikwad0927)
- [LinkedIn](https://www.linkedin.com/in/abhinav-gaikwad-99091a436/)

