#!/usr/bin/env bash

set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

exec > >(tee -a /var/log/monitoring-bootstrap.log) 2>&1

echo "Starting monitoring server bootstrap..."

# Install required packages
apt-get update

apt-get install -y \
    ca-certificates \
    curl \
    unzip \
    jq \
    python3 \
    docker.io \
    docker-compose-v2 \
    snapd

# Start Docker
systemctl enable --now docker

# Install SSM Agent if not already installed
if ! snap list amazon-ssm-agent >/dev/null 2>&1; then
    snap install amazon-ssm-agent --classic
fi

snap start --enable amazon-ssm-agent

# Create monitoring directories
mkdir -p /opt/monitoring/prometheus
mkdir -p /opt/monitoring/grafana
mkdir -p /opt/monitoring/alertmanager
mkdir -p /opt/monitoring/blackbox

# Verify required tools
docker --version
docker compose version
python3 --version

systemctl is-active docker

# Create runtime readiness marker
mkdir -p /var/lib/monitoring

touch /var/lib/monitoring/runtime-ready

echo "Monitoring server bootstrap completed successfully."
