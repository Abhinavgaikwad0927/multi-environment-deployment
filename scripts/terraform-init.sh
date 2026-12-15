#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ENVIRONMENT="${1:?Usage: terraform-init.sh shared|dev|qa|prod|monitoring}"

case "$ENVIRONMENT" in

    shared)
        TF_DIR="$ROOT/terraform/shared"
        ;;

    dev|qa|prod|monitoring)
        TF_DIR="$ROOT/terraform/environments/$ENVIRONMENT"
        ;;

    *)
        echo "ERROR: Invalid environment: $ENVIRONMENT" >&2
        exit 1
        ;;

esac

: "${EXPECTED_AWS_ACCOUNT_ID:?Expected AWS account is required}"

export TF_IN_AUTOMATION=true
export TF_INPUT=false
export AWS_PAGER=""

# Cache is optional and scoped to a Jenkins build.
# Local invocations retain the original initialization behavior.

CACHE_MARKER=""

if [ -n "${TF_INIT_CACHE_DIR:-}" ]; then
    mkdir -p "$TF_INIT_CACHE_DIR"

    CACHE_MARKER="$TF_INIT_CACHE_DIR/$ENVIRONMENT"

    if [ -f "$CACHE_MARKER" ] &&
       [ -f "$TF_DIR/backend.tf" ] &&
       [ -f "$TF_DIR/.terraform/terraform.tfstate" ]; then

        echo "Terraform already initialized: $ENVIRONMENT"
        exit 0
    fi
fi

echo "======================================"
echo "Terraform backend initialization"
echo "Environment: $ENVIRONMENT"
echo "======================================"

python3 "$ROOT/scripts/configure-backend.py" \
    "$ENVIRONMENT"

terraform -chdir="$TF_DIR" init \
    -input=false \
    -reconfigure \
    -lockfile=readonly

terraform -chdir="$TF_DIR" validate

echo "======================================"
echo "Terraform initialization completed"
echo "Environment: $ENVIRONMENT"
echo "======================================"

if [ -n "$CACHE_MARKER" ]; then
    touch "$CACHE_MARKER"
fi
