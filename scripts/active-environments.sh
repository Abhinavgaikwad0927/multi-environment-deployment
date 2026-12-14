#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

MODE="${1:-applications}"
EXCLUDE="${2:-}"

python3 scripts/verify-aws-account.py >&2

if [ "$MODE" = "monitoring" ]; then
    TARGETS="monitoring"
elif [ "$MODE" = "applications" ]; then
    TARGETS="dev qa prod"
else
    echo "Invalid discovery mode" >&2
    exit 1
fi

for target in $TARGETS; do

    if [ "$target" = "$EXCLUDE" ]; then
        continue
    fi

    bash scripts/terraform-init.sh "$target" >&2

    STATE=$(terraform \
        -chdir="terraform/environments/$target" \
        state pull)

    if [ -z "$STATE" ]; then
        continue
    fi

    COUNT=$(printf '%s' "$STATE" | jq -er '
        [.resources[]? |
         select(.mode == "managed") |
         .instances[]?] | length
    ')

    if [ "$COUNT" -eq 0 ]; then
        continue
    fi

    if [ "$target" = "monitoring" ]; then
        KEY="instance_id"
    else
        KEY="instance_ids"
    fi

    printf '%s' "$STATE" | jq -e \
        --arg key "$KEY" \
        '.outputs[$key].value != null' \
        > /dev/null

    echo "$target"

done
