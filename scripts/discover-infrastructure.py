#!/usr/bin/env python3

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CONFIG = json.loads(
    (ROOT / "config/environments.json").read_text()
)


def run_json(command):
    return json.loads(
        subprocess.check_output(command, text=True)
    )


def terraform_outputs(directory):
    outputs = run_json([
        "terraform",
        f"-chdir={directory}",
        "output", "-json"
    ])

    return {
        key: item["value"]
        for key, item in outputs.items()
    }


def discover(environment):
    region = CONFIG["aws_region"]
    project = CONFIG["project"]

    directory = ROOT / CONFIG["environments"][
        environment
    ]["terraform_directory"]

    # Read infrastructure from Terraform state
    outputs = terraform_outputs(directory)
    registry = terraform_outputs(
        ROOT / "terraform/shared"
    )["registry_metadata"]

    if outputs["environment"] != environment:
        raise RuntimeError("Environment mismatch")

    if outputs["aws_region"] != region:
        raise RuntimeError("Region mismatch")

    instance_ids = list(outputs["instance_ids"].values())
    expected_count = 2 if environment == "prod" else 1

    if len(set(instance_ids)) != expected_count:
        raise RuntimeError("Unexpected instance count")

    # Verify AWS account against the ECR repository ARN
    identity = run_json([
        "aws", "sts", "get-caller-identity",
        "--region", region, "--output", "json"
    ])

    repository_arn = outputs["ecr_repository_arn"]

    if identity["Account"] != repository_arn.split(":")[4]:
        raise RuntimeError("AWS account mismatch")

    if registry["repository_arn"] != repository_arn:
        raise RuntimeError("ECR repository mismatch")

    if registry["aws_region"] != region:
        raise RuntimeError("ECR region mismatch")

    if registry["image_tag_mutability"] != "IMMUTABLE":
        raise RuntimeError("ECR tags must be immutable")

    # Retrieve actual EC2 information
    result = run_json([
        "aws", "ec2", "describe-instances",
        "--region", region,
        "--instance-ids", *instance_ids,
        "--output", "json"
    ])

    instances = []

    for reservation in result["Reservations"]:
        for instance in reservation["Instances"]:
            tags = {
                tag["Key"]: tag["Value"]
                for tag in instance.get("Tags", [])
            }

            if instance["State"]["Name"] != "running":
                raise RuntimeError("EC2 instance is not running")

            if instance["VpcId"] != outputs["vpc_id"]:
                raise RuntimeError("VPC mismatch")

            if tags.get("Environment") != environment:
                raise RuntimeError("Environment tag mismatch")

            if tags.get("Project") != project:
                raise RuntimeError("Project tag mismatch")

            if environment == "prod" and instance.get("PublicIpAddress"):
                raise RuntimeError("Production instance has public IP")

            instances.append({
                "instance_id": instance["InstanceId"],
                "instance_type": instance["InstanceType"],
                "private_ip": instance.get("PrivateIpAddress"),
                "public_ip": instance.get("PublicIpAddress"),
                "availability_zone": instance["Placement"]["AvailabilityZone"],
                "state": instance["State"]["Name"]
            })

    if {i["instance_id"] for i in instances} != set(instance_ids):
        raise RuntimeError("Missing expected instances")

    if environment == "prod":
        if len({i["availability_zone"] for i in instances}) != 2:
            raise RuntimeError("Production instances must span two AZs")

    return {
        "source": "terraform-state-and-aws",
        "metadata": {
            "project_name": project,
            "environment": environment,
            "aws_region": region,
            "account_id": identity["Account"],
            "application_port": CONFIG["container_port"],
            "application_url": outputs["application_url"],
            "health_check_url": outputs["health_check_url"]
        },
        "registry": registry,
        "instance_count": len(instances),
        "instances": instances
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("environment", choices=["dev", "qa", "prod"])
    parser.add_argument("--require-instances", action="store_true")
    args = parser.parse_args()

    try:
        print(json.dumps(discover(args.environment), indent=2))
    except (RuntimeError, KeyError, ValueError,
            subprocess.CalledProcessError, OSError) as error:
        sys.exit(f"ERROR: {error}")

