#!/usr/bin/env bash

set -euo pipefail

umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ENVIRONMENT="${1:?Usage: backup-terraform-state.sh bootstrap|shared|dev|qa|prod}"

case "$ENVIRONMENT" in

    bootstrap|shared)
        TF_DIR="$ROOT/terraform/$ENVIRONMENT"
        ;;

    dev|qa|prod)
        TF_DIR="$ROOT/terraform/environments/$ENVIRONMENT"
        ;;

    *)
        echo "ERROR: Invalid environment" >&2
        exit 1
        ;;

esac

: "${EXPECTED_AWS_ACCOUNT_ID:?Expected AWS account is required}"

export AWS_PAGER=""

ACCOUNT_ID=$(aws sts get-caller-identity \
    --query Account \
    --output text)

if [[ "$ACCOUNT_ID" != "$EXPECTED_AWS_ACCOUNT_ID" ]]; then
    echo "ERROR: AWS account mismatch" >&2
    exit 1
fi

# Verify backend metadata

python3 - "$TF_DIR" "$ENVIRONMENT" "$ACCOUNT_ID" <<'PY'
import json
import sys
from pathlib import Path

directory = Path(sys.argv[1])
environment = sys.argv[2]
account = sys.argv[3]

metadata_file = directory / ".terraform/terraform.tfstate"

if not metadata_file.is_file():
    sys.exit("ERROR: Backend is not initialized")

metadata = json.loads(metadata_file.read_text())

backend = metadata.get("backend", {})
config = backend.get("config", {})

expected_bucket = (
    f"multi-environment-deployment-tfstate-"
    f"{account}-ap-south-1"
)

expected_key = f"{environment}/terraform.tfstate"

if backend.get("type") != "s3":
    sys.exit("ERROR: Expected S3 backend")

if config.get("bucket") != expected_bucket:
    sys.exit("ERROR: Backend bucket mismatch")

if config.get("key") != expected_key:
    sys.exit("ERROR: Backend state key mismatch")

if config.get("region") != "ap-south-1":
    sys.exit("ERROR: Backend region mismatch")

print("Backend configuration verified")
PY

# Verify default workspace

WORKSPACE=$(terraform -chdir="$TF_DIR" workspace show)

if [[ "$WORKSPACE" != "default" ]]; then
    echo "ERROR: Unexpected Terraform workspace" >&2
    exit 1
fi

# Prepare secure backup directory

BACKUP_DIR="$HOME/.terraform-backups/multi-environment-deployment/$ENVIRONMENT"

mkdir -p "$BACKUP_DIR"

chmod 700 "$BACKUP_DIR"

BACKUP_FILE="$BACKUP_DIR/state-$(date -u +%Y%m%dT%H%M%SZ)-$$.tfstate"

TEMP_FILE=$(mktemp "$BACKUP_DIR/.state-XXXXXX")

trap 'rm -f "$TEMP_FILE"' EXIT

echo "======================================"
echo "Starting Terraform state backup"
echo "Environment: $ENVIRONMENT"
echo "======================================"

# Retrieve remote state

terraform -chdir="$TF_DIR" state pull \
    > "$TEMP_FILE"

if [[ ! -s "$TEMP_FILE" ]]; then
    echo "ERROR: No remote state available" >&2
    exit 1
fi

# Validate state structure

python3 - "$TEMP_FILE" <<'PY'
import json
import sys

with open(sys.argv[1]) as file:
    state = json.load(file)

required = {
    "version",
    "serial",
    "lineage",
    "resources"
}

if not required.issubset(state):
    sys.exit("ERROR: Invalid Terraform state")

if not state["lineage"]:
    sys.exit("ERROR: Missing state lineage")

print("State JSON validation: PASSED")
print(f"State format version: {state['version']}")
print(f"State serial: {state['serial']}")
print(f"State lineage: {state['lineage']}")
print(f"Resource entries: {len(state['resources'])}")
PY

# Save validated backup

mv "$TEMP_FILE" "$BACKUP_FILE"

chmod 600 "$BACKUP_FILE"

# Generate integrity checksum

(
    cd "$BACKUP_DIR"

    shasum -a 256 "$(basename "$BACKUP_FILE")" \
        > "$(basename "$BACKUP_FILE").sha256"
)

chmod 600 "$BACKUP_FILE.sha256"

echo "======================================"
echo "State backup completed successfully"
echo "Environment: $ENVIRONMENT"
echo "Backup: $BACKUP_FILE"
echo "Checksum: $BACKUP_FILE.sha256"
echo "======================================"

