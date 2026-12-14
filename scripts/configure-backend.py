#!/usr/bin/env python3

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

CONFIG = json.loads(
    (ROOT / "config/environments.json").read_text()
)

REGION = CONFIG["aws_region"]
PROJECT = CONFIG["project"]


def aws_json(arguments):
    return json.loads(
        subprocess.check_output([
            "aws",
            "--region", REGION,
            "--no-cli-pager",
            *arguments,
            "--output", "json"
        ], text=True)
    )


def get_account_id():
    identity = aws_json([
        "sts", "get-caller-identity"
    ])

    account_id = identity["Account"]

    if not re.fullmatch(r"[0-9]{12}", account_id):
        raise RuntimeError("Invalid AWS account ID")

    return account_id


def get_target(environment):
    if environment == "shared":
        return (
            ROOT / "terraform/shared",
            "shared/terraform.tfstate"
        )

    if environment == "monitoring":
        return (
            ROOT / "terraform/environments/monitoring",
            "monitoring/terraform.tfstate"
        )

    settings = CONFIG["environments"][environment]

    return (
        ROOT / settings["terraform_directory"],
        settings["state_key"]
    )


def verify_bucket(bucket, account_id):
    subprocess.run([
        "aws", "s3api", "head-bucket",
        "--bucket", bucket,
        "--expected-bucket-owner", account_id,
        "--region", REGION,
        "--no-cli-pager"
    ], check=True)

    versioning = aws_json([
        "s3api", "get-bucket-versioning",
        "--bucket", bucket,
        "--expected-bucket-owner", account_id
    ])

    if versioning.get("Status") != "Enabled":
        raise RuntimeError(
            "State bucket versioning is not enabled"
        )


def render_backend(bucket, key, account_id):
    return f'''terraform {{
  backend "s3" {{
    bucket                = "{bucket}"
    key                   = "{key}"
    region                = "{REGION}"
    encrypt               = true
    use_lockfile          = true
    allowed_account_ids   = ["{account_id}"]
  }}
}}
'''


def write_backend(path, content):
    with tempfile.NamedTemporaryFile(
        mode="w",
        dir=path.parent,
        prefix=".backend-",
        delete=False
    ) as temporary:

        temporary.write(content)
        temporary_path = Path(temporary.name)

    try:
        os.chmod(temporary_path, 0o600)
        os.replace(temporary_path, path)
    finally:
        temporary_path.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(
        description="Configure Terraform S3 backend"
    )

    parser.add_argument(
        "environment",
        choices=["shared", "dev", "qa", "prod", "monitoring"]
    )

    parser.add_argument(
        "--dry-run",
        action="store_true"
    )

    args = parser.parse_args()

    expected_account = os.environ.get(
        "EXPECTED_AWS_ACCOUNT_ID"
    )

    if not expected_account:
        raise RuntimeError(
            "EXPECTED_AWS_ACCOUNT_ID is required"
        )

    account_id = get_account_id()

    if account_id != expected_account:
        raise RuntimeError(
            "Active AWS account does not match "
            "EXPECTED_AWS_ACCOUNT_ID"
        )

    bucket = (
        f"{PROJECT}-tfstate-"
        f"{account_id}-{REGION}"
    )

    directory, key = get_target(args.environment)

    if not directory.is_dir():
        raise RuntimeError(
            f"Terraform directory not found: {directory}"
        )

    expected_key = (
        f"{args.environment}/terraform.tfstate"
    )

    if key != expected_key:
        raise RuntimeError("Unexpected state key")

    verify_bucket(bucket, account_id)

    content = render_backend(
        bucket,
        key,
        account_id
    )

    if args.dry_run:
        print(content)
        return

    backend_file = directory / "backend.tf"

    write_backend(backend_file, content)

    print(f"Environment: {args.environment}")
    print(f"Bucket: {bucket}")
    print(f"State key: {key}")
    print(f"Region: {REGION}")
    print("State locking: enabled")
    print(f"Generated: {backend_file}")


if __name__ == "__main__":
    try:
        main()

    except (
        RuntimeError,
        OSError,
        KeyError,
        subprocess.CalledProcessError,
        json.JSONDecodeError
    ) as error:

        print(f"ERROR: {error}", file=sys.stderr)
        sys.exit(1)

