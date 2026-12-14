#!/usr/bin/env python3
import yaml
import argparse
import json
import re
import subprocess
import sys

from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]

INSTANCE_ID_PATTERN = re.compile(
    r"i-(?:[0-9a-f]{8}|[0-9a-f]{17})"
)


def validate_discovery(discovery, environment):

    if not isinstance(discovery, dict):
        raise ValueError(
            "Discovery response must be a JSON object"
        )

    if discovery.get("source") != "terraform-state-and-aws":
        raise ValueError(
            "Expected live infrastructure discovery"
        )

    metadata = discovery.get("metadata")
    registry = discovery.get("registry")
    instances = discovery.get("instances")
    instance_count = discovery.get("instance_count")

    if not isinstance(metadata, dict):
        raise ValueError(
            "Invalid deployment metadata"
        )

    if not isinstance(registry, dict):
        raise ValueError(
            "Invalid registry metadata"
        )

    if not isinstance(instances, list):
        raise ValueError(
            "Invalid instance list"
        )

    if metadata.get("environment") != environment:
        raise ValueError(
            "Discovery environment mismatch"
        )

    if metadata.get("aws_region") != "ap-south-1":
        raise ValueError(
            "Unexpected AWS region"
        )

    if metadata.get("application_port") != 8080:
        raise ValueError(
            "Unexpected application port"
        )

    repository_url = registry.get("repository_url")

    if (
        not isinstance(repository_url, str)
        or not repository_url.strip()
    ):
        raise ValueError(
            "Missing ECR repository URL"
        )

    if type(instance_count) is not int:
        raise ValueError(
            "Invalid instance count"
        )

    if instance_count != len(instances):
        raise ValueError(
            "Discovery instance count mismatch"
        )

    if not instances:
        raise ValueError(
            "No eligible running instances found"
        )

    if environment in ("dev", "qa") and len(instances) != 1:
        raise ValueError(
            "Expected exactly one instance for DEV or QA"
        )

    seen_ids = set()

    required_fields = {
        "instance_id",
        "private_ip",
        "public_ip",
        "availability_zone",
        "state"
    }

    for instance in instances:

        if not isinstance(instance, dict):
            raise ValueError(
                "Invalid instance metadata"
            )

        missing_fields = (
            required_fields - instance.keys()
        )

        if missing_fields:
            raise ValueError(
                "Missing instance fields: "
                + ", ".join(sorted(missing_fields))
            )

        instance_id = instance["instance_id"]

        if (
            not isinstance(instance_id, str)
            or not INSTANCE_ID_PATTERN.fullmatch(instance_id)
        ):
            raise ValueError(
                "Invalid EC2 instance ID"
            )

        if instance_id in seen_ids:
            raise ValueError(
                f"Duplicate instance ID: {instance_id}"
            )

        seen_ids.add(instance_id)

        if instance["state"] != "running":
            raise ValueError(
                f"Instance is not running: {instance_id}"
            )

        if (
            environment == "prod"
            and instance["public_ip"] is not None
        ):
            raise ValueError(
                f"Unexpected production public IP: {instance_id}"
            )

        if (
            not isinstance(instance["private_ip"], str)
            or not instance["private_ip"].strip()
        ):
            raise ValueError(
                f"Missing private IP: {instance_id}"
            )

        if (
            not isinstance(instance["availability_zone"], str)
            or not instance["availability_zone"].startswith(
                metadata["aws_region"]
            )
        ):
            raise ValueError(
                f"Unexpected availability zone: {instance_id}"
            )

    return metadata, registry, instances


def build_inventory(
    environment,
    ssm_bucket,
    metadata,
    registry,
    instances
):
    inventory = {
        "all": {
            "children": {
                environment: {
                    "hosts": {},
                    "vars": {
                        "ansible_connection": "amazon.aws.aws_ssm",
                        "ansible_aws_ssm_region": metadata["aws_region"],
                        "ansible_aws_ssm_bucket_name": ssm_bucket,
                        "ansible_python_interpreter": "/usr/bin/python3",
                        "ansible_become": True,
                        "deployment_environment": environment,
                        "application_port": metadata["application_port"],
                        "ecr_repository_url": registry["repository_url"]
                    }
                }
            }
        }
    }

    hosts = inventory["all"]["children"][environment]["hosts"]

    for instance in instances:
        instance_id = instance["instance_id"]

        hosts[instance_id] = {
            "ansible_host": instance_id,
            "ec2_instance_id": instance_id,
            "ec2_private_ip": instance["private_ip"],
            "ec2_public_ip": instance["public_ip"],
            "availability_zone": instance["availability_zone"]
        }

    return inventory

def main():

    parser = argparse.ArgumentParser(
        description="Generate Ansible inventory from AWS discovery"
    )

    parser.add_argument(
        "environment",
        choices=["dev", "qa", "prod"]
    )

    parser.add_argument(
        "--ssm-bucket",
        required=True,
        help="S3 bucket used for Ansible SSM file transfers"
    )

    args = parser.parse_args()

    if not args.ssm_bucket.strip():
        parser.error("SSM bucket cannot be empty")

    try:

        discovery = json.loads(
            subprocess.check_output([
                sys.executable,
                str(
                    ROOT / "scripts/discover-infrastructure.py"
                ),
                args.environment,
                "--require-instances"
            ], text=True)
        )

    except (
        subprocess.CalledProcessError,
        json.JSONDecodeError,
        OSError
    ):

        sys.exit(
            "ERROR: Infrastructure discovery failed"
        )

    try:

        metadata, registry, instances = validate_discovery(
            discovery,
            args.environment
        )

        inventory = build_inventory(
            args.environment,
            args.ssm_bucket,
            metadata,
            registry,
            instances
        )

    except (ValueError, KeyError, TypeError) as error:
        sys.exit(
            f"ERROR: Invalid discovery response: {error}"
        )

    print(yaml.safe_dump(inventory, sort_keys=False), end="")


if __name__ == "__main__":
    main()