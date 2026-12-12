#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT"

: "${EXPECTED_AWS_ACCOUNT_ID:?Expected AWS account is required}"

export AWS_PAGER=""
export TF_IN_AUTOMATION=true
export TF_INPUT=false

run_test() {

    local name="$1"

    shift

    echo "======================================"
    echo "RUNNING: $name"
    echo "======================================"

    "$@"

    echo "PASS: $name"
}

run_test \
    "Terraform formatting" \
    terraform fmt -check -recursive terraform/

for module in terraform/modules/*
do
    if [[ -d "$module" ]]; then
        run_test \
            "Module validation: $module" \
            terraform -chdir="$module" validate
    fi
done

for directory in \
    terraform/bootstrap \
    terraform/shared \
    terraform/environments/dev \
    terraform/environments/qa \
    terraform/environments/prod
do
    run_test \
        "Root validation: $directory" \
        terraform -chdir="$directory" validate

    workspace=$(terraform -chdir="$directory" workspace show)

    if [[ "$workspace" != "default" ]]; then
        echo "FAIL: Unexpected workspace in $directory"
        exit 1
    fi

    echo "PASS: Default workspace verified"
done

run_test \
    "Environment configuration validation" \
    python3 scripts/validate-environments.py

run_test \
    "Deployment metadata validation" \
    python3 tests/test-deployment-metadata.py

run_test \
    "EC2 bootstrap validation" \
    python3 tests/bootstrap/test-bootstrap.py

run_test \
    "Remote backend configuration validation" \
    python3 tests/test-backend-configuration.py

run_test \
    "Backend negative testing" \
    ./tests/test-backend-negative.sh

echo "======================================"
echo "ALL INFRASTRUCTURE REGRESSION TESTS PASSED"
echo "======================================"

