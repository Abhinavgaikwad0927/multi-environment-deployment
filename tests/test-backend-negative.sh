#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT"

: "${EXPECTED_AWS_ACCOUNT_ID:?Expected AWS account is required}"

export AWS_PAGER=""

PASSED=0
FAILED=0

expect_failure() {

    local test_name="$1"
    local expected_pattern="$2"

    shift 2

    local output

    echo "--------------------------------------"
    echo "TEST: $test_name"

    if output=$("$@" 2>&1); then

        echo "FAIL: Command unexpectedly succeeded"

        FAILED=$((FAILED + 1))

    elif grep -Eiq "$expected_pattern" <<< "$output"; then

        echo "PASS: Expected rejection received"

        PASSED=$((PASSED + 1))

    else

        echo "FAIL: Command failed for an unexpected reason"

        printf '%s\n' "$output"

        FAILED=$((FAILED + 1))

    fi
}

# Invalid environment tests

expect_failure \
    "Backend generator rejects invalid environment" \
    "invalid choice|invalid environment" \
    python3 scripts/configure-backend.py staging

expect_failure \
    "Initialization rejects invalid environment" \
    "invalid|usage|unsupported" \
    ./scripts/terraform-init.sh staging

expect_failure \
    "Backup rejects invalid environment" \
    "invalid environment" \
    ./scripts/backup-terraform-state.sh staging

# Incorrect AWS account tests

expect_failure \
    "Backend generator rejects wrong AWS account" \
    "account.*mismatch|account.*match|expected.*account" \
    env EXPECTED_AWS_ACCOUNT_ID=000000000000 \
    python3 scripts/configure-backend.py dev

expect_failure \
    "Initialization rejects wrong AWS account" \
    "account.*mismatch|account.*match|expected.*account" \
    env EXPECTED_AWS_ACCOUNT_ID=000000000000 \
    ./scripts/terraform-init.sh dev

expect_failure \
    "Backup rejects wrong AWS account" \
    "account mismatch" \
    env EXPECTED_AWS_ACCOUNT_ID=000000000000 \
    ./scripts/backup-terraform-state.sh bootstrap

# Missing AWS account tests

expect_failure \
    "Backend generator rejects missing account" \
    "EXPECTED_AWS_ACCOUNT_ID|expected.*account" \
    env -u EXPECTED_AWS_ACCOUNT_ID \
    python3 scripts/configure-backend.py dev

expect_failure \
    "Initialization rejects missing account" \
    "EXPECTED_AWS_ACCOUNT_ID|expected.*account" \
    env -u EXPECTED_AWS_ACCOUNT_ID \
    ./scripts/terraform-init.sh dev

expect_failure \
    "Backup rejects missing account" \
    "EXPECTED_AWS_ACCOUNT_ID|expected.*account" \
    env -u EXPECTED_AWS_ACCOUNT_ID \
    ./scripts/backup-terraform-state.sh bootstrap

echo "======================================"
echo "BACKEND NEGATIVE TEST SUMMARY"
echo "Passed: $PASSED"
echo "Failed: $FAILED"
echo "Total: $((PASSED + FAILED))"
echo "======================================"

if [[ "$FAILED" -ne 0 ]]; then

    echo "NEGATIVE TEST SUITE FAILED"

    exit 1

fi

echo "ALL BACKEND NEGATIVE TESTS PASSED"

