#!/bin/bash

set -Eeuo pipefail

export DEBIAN_FRONTEND=noninteractive

exec > >(tee -a /var/log/application-bootstrap.log) 2>&1

trap 'echo "ERROR: Bootstrap failed at line $LINENO" >&2' ERR

echo "======================================"
echo "Starting EC2 initialization"
echo "Environment: $APP_ENV"
echo "AWS Region: $AWS_REGION"
echo "======================================"

retry() {
    local attempts=5
    local delay=15
    local count=1

    until "$@"; do
        if (( count >= attempts )); then
            echo "ERROR: Command failed after $attempts attempts"
            return 1
        fi

        echo "Retrying in $delay seconds..."
        sleep "$delay"

        count=$((count + 1))
    done
}

# Update package information

echo "[1/7] Updating package information..."

retry apt-get update

# Install required packages

echo "[2/7] Installing runtime dependencies..."

retry apt-get install -y \
    ca-certificates \
    curl \
    unzip \
    jq \
    docker.io \
    python3 \
    snapd

# Configure Docker

echo "[3/7] Configuring Docker..."

systemctl enable --now docker

docker info > /dev/null

# Install AWS CLI v2

echo "[4/7] Installing AWS CLI..."

if ! command -v aws >/dev/null 2>&1; then

    WORK_DIR=$(mktemp -d)

    retry curl \
        --fail \
        --silent \
        --show-error \
        --location \
        --connect-timeout 10 \
        --max-time 180 \
        "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" \
        -o "$WORK_DIR/awscliv2.zip"

    unzip -q "$WORK_DIR/awscliv2.zip" \
        -d "$WORK_DIR"

    "$WORK_DIR/aws/install"

    rm -rf "$WORK_DIR"

fi

aws --version

# Configure SSM Agent

echo "[5/7] Configuring SSM Agent..."

if systemctl cat amazon-ssm-agent.service >/dev/null 2>&1; then

    systemctl enable --now amazon-ssm-agent

elif snap list amazon-ssm-agent >/dev/null 2>&1; then

    snap start --enable amazon-ssm-agent

else

    retry snap install amazon-ssm-agent --classic

    snap start --enable amazon-ssm-agent

fi

# Verify AWS instance credentials

echo "[6/7] Verifying AWS identity..."

retry aws sts get-caller-identity \
    --region "$AWS_REGION" \
    --no-cli-pager

# Prepare application directories

echo "[7/7] Preparing application directories..."

install -d -m 0755 /opt/deployment-app

install -d -m 0750 /var/log/deployment-app

install -d -m 0750 /var/lib/deployment-app

touch /var/lib/deployment-app/runtime-ready

echo "======================================"
echo "Runtime initialization completed"
echo "Environment: $APP_ENV"
echo "======================================"

