#!/usr/bin/env bash

set -euo pipefail

BASE_URL="${1:?Usage: smoke-test.sh URL ENV VERSION}"
EXPECTED_ENV="${2:?Environment is required}"
EXPECTED_VERSION="${3:?Version is required}"

BASE_URL="${BASE_URL%/}"

fail() {
    echo "FAIL: $1" >&2
    exit 1
}

echo "======================================"
echo "Running automated smoke tests"
echo "URL: $BASE_URL"
echo "Environment: $EXPECTED_ENV"
echo "Version: $EXPECTED_VERSION"
echo "======================================"

echo "[1/4] Checking health endpoint..."

HEALTH=$(curl -fsS \
    --connect-timeout 5 \
    --max-time 10 \
    "$BASE_URL/health") \
    || fail "Health endpoint unavailable"

if [[ "$HEALTH" != '{"status":"healthy"}' ]]; then
    fail "Unexpected health response"
fi

echo "PASS: Health endpoint"

echo "[2/4] Checking application content..."

PAGE=$(curl -fsS \
    --max-time 10 \
    "$BASE_URL/") \
    || fail "Application unavailable"

if ! grep -Fq "Multi-Environment Deployment Automation" <<< "$PAGE"; then
    fail "Expected application content not found"
fi

echo "PASS: Application content"

echo "[3/4] Checking runtime environment..."

CONFIG=$(curl -fsS \
    --max-time 10 \
    "$BASE_URL/config.js") \
    || fail "Runtime configuration unavailable"

if ! grep -Fq "\"environment\": \"$EXPECTED_ENV\"" <<< "$CONFIG"; then
    fail "Environment mismatch"
fi

echo "PASS: Environment validation"

echo "[4/4] Checking application version..."

if ! grep -Fq "\"version\": \"$EXPECTED_VERSION\"" <<< "$CONFIG"; then
    fail "Version mismatch"
fi

echo "PASS: Version validation"

echo "======================================"
echo "ALL SMOKE TESTS PASSED"
echo "======================================"

exit 0

