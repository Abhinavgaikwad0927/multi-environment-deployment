#!/usr/bin/env python3

import json
import os
import sys

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

CONFIG = json.loads(
    (ROOT / "config/environments.json").read_text()
)

ACCOUNT_ID = os.environ.get(
    "EXPECTED_AWS_ACCOUNT_ID"
)

REGION = CONFIG["aws_region"]
PROJECT = CONFIG["project"]


def require(condition, message):
    if not condition:
        sys.exit(f"FAIL: {message}")


require(
    bool(ACCOUNT_ID),
    "EXPECTED_AWS_ACCOUNT_ID is required"
)

EXPECTED_BUCKET = (
    f"{PROJECT}-tfstate-{ACCOUNT_ID}-{REGION}"
)

directories = {
    "bootstrap": ROOT / "terraform/bootstrap",
    "shared": ROOT / "terraform/shared",
    "dev": ROOT / "terraform/environments/dev",
    "qa": ROOT / "terraform/environments/qa",
    "prod": ROOT / "terraform/environments/prod"
}

state_keys = set()

for environment, directory in directories.items():

    metadata_file = (
        directory / ".terraform/terraform.tfstate"
    )

    require(
        metadata_file.is_file(),
        f"{environment}: Backend not initialized"
    )

    metadata = json.loads(
        metadata_file.read_text()
    )

    backend = metadata.get("backend", {})

    require(
        backend.get("type") == "s3",
        f"{environment}: Expected S3 backend"
    )

    settings = backend.get("config", {})

    expected_key = (
        f"{environment}/terraform.tfstate"
    )

    require(
        settings.get("bucket") == EXPECTED_BUCKET,
        f"{environment}: Incorrect bucket"
    )

    require(
        settings.get("key") == expected_key,
        f"{environment}: Incorrect state key"
    )

    require(
        settings.get("region") == REGION,
        f"{environment}: Incorrect region"
    )

    require(
        settings.get("encrypt") is True,
        f"{environment}: Encryption disabled"
    )

    require(
        settings.get("use_lockfile") is True,
        f"{environment}: State locking disabled"
    )

    if environment != "bootstrap":

        require(
            ACCOUNT_ID in (
                settings.get("allowed_account_ids") or []
            ),
            f"{environment}: Account restriction missing"
        )

    require(
        settings["key"] not in state_keys,
        "Duplicate state key detected"
    )

    state_keys.add(settings["key"])

    print(f"PASS: {environment.upper()} backend")

require(
    len(state_keys) == 5,
    "Expected five independent state keys"
)

print("PASS: Independent state keys")
print("PASS: S3 encryption configured")
print("PASS: Native S3 state locking configured")
print("ALL BACKEND CONFIGURATION TESTS PASSED")

