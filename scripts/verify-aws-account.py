#!/usr/bin/env python3

import json
import os
import re
import subprocess
import sys


def verify_account():

    expected = os.environ.get(
        "EXPECTED_AWS_ACCOUNT_ID", ""
    )

    region = os.environ.get(
        "AWS_REGION", ""
    )

    if not expected:

        raise RuntimeError(
            "EXPECTED_AWS_ACCOUNT_ID is required"
        )

    if not re.fullmatch(r"[0-9]{12}", expected):

        raise RuntimeError(
            "Invalid expected AWS account ID"
        )

    if region != "ap-south-1":

        raise RuntimeError(
            "Unexpected AWS region"
        )

    default_region = os.environ.get(
        "AWS_DEFAULT_REGION"
    )

    if default_region and default_region != region:

        raise RuntimeError(
            "AWS region configuration mismatch"
        )

    command = [
        "aws",
        "--region", region,
        "--no-cli-pager",
        "sts",
        "get-caller-identity",
        "--output", "json"
    ]

    try:

        response = subprocess.check_output(
            command,
            text=True,
            stderr=subprocess.PIPE,
            timeout=30
        )

    except subprocess.CalledProcessError as error:

        raise RuntimeError(
            "AWS identity verification failed"
        ) from error

    except subprocess.TimeoutExpired as error:

        raise RuntimeError(
            "AWS identity verification timed out"
        ) from error

    except OSError as error:

        raise RuntimeError(
            "Unable to execute AWS CLI"
        ) from error

    try:

        identity = json.loads(response)

    except json.JSONDecodeError as error:

        raise RuntimeError(
            "Invalid AWS identity JSON"
        ) from error

    if not isinstance(identity, dict):

        raise RuntimeError(
            "Invalid AWS identity response"
        )

    actual = identity.get("Account")

    if not isinstance(actual, str):

        raise RuntimeError(
            "AWS account ID missing or invalid"
        )

    if not re.fullmatch(r"[0-9]{12}", actual):

        raise RuntimeError(
            "AWS account ID missing or invalid"
        )

    if actual != expected:

        raise RuntimeError(
            "AWS account mismatch"
        )

    return {
        "status": "verified",
        "account_id": actual,
        "aws_region": region
    }


def main():

    try:

        result = verify_account()

    except RuntimeError as error:

        print(
            f"ERROR: {error}",
            file=sys.stderr
        )

        sys.exit(1)

    print(json.dumps(result, indent=2))


if __name__ == "__main__":

    main()
