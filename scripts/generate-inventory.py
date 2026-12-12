#!/usr/bin/env python3

import argparse
import json
import subprocess
import sys

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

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

try:
    discovery = json.loads(
        subprocess.check_output([
            sys.executable,
            str(ROOT / "scripts/discover-infrastructure.py"),
            args.environment,
            "--require-instances"
        ], text=True)
    )

except (subprocess.CalledProcessError, json.JSONDecodeError):
    sys.exit("ERROR: Infrastructure discovery failed")

metadata = discovery["metadata"]

inventory = {
    "all": {
        "children": [args.environment]
    },

    args.environment: {
        "hosts": [],
        "vars": {
            "ansible_connection": "amazon.aws.aws_ssm",

            "ansible_aws_ssm_region": metadata["aws_region"],

            "ansible_aws_ssm_bucket_name": args.ssm_bucket,

            "ansible_python_interpreter": "/usr/bin/python3",

            "deployment_environment": args.environment,

            "application_port": metadata["application_port"],

            "ecr_repository_url": discovery["registry"][
                "repository_url"
            ]
        }
    },

    "_meta": {
        "hostvars": {}
    }
}

for instance in discovery["instances"]:
    instance_id = instance["instance_id"]

    inventory[args.environment]["hosts"].append(
        instance_id
    )

    inventory["_meta"]["hostvars"][instance_id] = {
        "ansible_host": instance_id,
        "ec2_instance_id": instance_id,
        "ec2_private_ip": instance["private_ip"],
        "ec2_public_ip": instance["public_ip"],
        "availability_zone": instance["availability_zone"]
    }

print(json.dumps(inventory, indent=2))

