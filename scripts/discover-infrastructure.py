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
    try:
        result = subprocess.check_output(
            command,
            text=True
        )

        return json.loads(result)

    except subprocess.CalledProcessError as error:
        raise RuntimeError(
            f"Command failed with exit code {error.returncode}"
        ) from error

    except json.JSONDecodeError as error:
        raise RuntimeError(
            "Command did not return valid JSON"
        ) from error


def terraform_output(directory, output_name):
    outputs = run_json([
        "terraform",
        f"-chdir={directory}",
        "output",
        "-json"
    ])

    if output_name not in outputs:
        raise RuntimeError(
            f"Output '{output_name}' is unavailable. "
            "Infrastructure may not have been applied."
        )

    return outputs[output_name]["value"]


def discover_plan(directory, plan_file):
    plan = run_json([
        "terraform",
        f"-chdir={directory}",
        "show",
        "-json",
        plan_file
    ])

    output = plan.get(
        "output_changes", {}
    ).get("deployment_metadata")

    if not output:
        raise RuntimeError(
            "deployment_metadata missing from plan"
        )

    return {
        "source": "terraform-plan",
        "deployment_ready": False,
        "metadata": output.get("after"),
        "unknown_fields": output.get("after_unknown")
    }


def aws_json(region, arguments):
    return run_json([
        "aws",
        "--region",
        region,
        "--no-cli-pager",
        *arguments,
        "--output",
        "json"
    ])


def verify_account(metadata):
    identity = aws_json(
        metadata["aws_region"],
        ["sts", "get-caller-identity"]
    )

    if identity["Account"] != metadata["account_id"]:
        raise RuntimeError(
            "AWS account does not match Terraform state"
        )


def discover_instances(metadata):
    region = metadata["aws_region"]

    if metadata["deployment_strategy"] == "rolling":
        result = aws_json(region, [
            "autoscaling",
            "describe-auto-scaling-groups",
            "--auto-scaling-group-names",
            metadata["autoscaling_group_name"]
        ])

        groups = result["AutoScalingGroups"]

        if len(groups) != 1:
            raise RuntimeError(
                "Expected exactly one Auto Scaling Group"
            )

        instance_ids = [
            instance["InstanceId"]
            for instance in groups[0]["Instances"]
            if instance["LifecycleState"] == "InService"
            and instance["HealthStatus"] == "Healthy"
        ]

    else:
        instance_ids = [metadata["instance_id"]]

    if not instance_ids:
        return []

    result = aws_json(region, [
        "ec2",
        "describe-instances",
        "--instance-ids",
        *instance_ids
    ])

    instances = []

    for reservation in result["Reservations"]:
        for instance in reservation["Instances"]:

            if instance["State"]["Name"] != "running":
                continue

            if instance["VpcId"] != metadata["vpc_id"]:
                raise RuntimeError(
                    "Instance belongs to an unexpected VPC"
                )

            tags = {
                tag["Key"]: tag["Value"]
                for tag in instance.get("Tags", [])
            }

            if tags.get("Environment") != metadata["environment"]:
                raise RuntimeError(
                    "Instance environment tag mismatch"
                )

            if tags.get("Project") != metadata["project_name"]:
                raise RuntimeError(
                    "Instance project tag mismatch"
                )

            if (
                metadata["environment"] == "prod"
                and instance.get("PublicIpAddress")
            ):
                raise RuntimeError(
                    "Unexpected public IP on production instance"
                )

            instances.append({
                "instance_id": instance["InstanceId"],
                "instance_type": instance["InstanceType"],
                "private_ip": instance.get("PrivateIpAddress"),
                "public_ip": instance.get("PublicIpAddress"),
                "availability_zone": instance["Placement"][
                    "AvailabilityZone"
                ],
                "state": instance["State"]["Name"]
            })

    return sorted(
        instances,
        key=lambda instance: instance["instance_id"]
    )


def discover_live(directory, environment):
    metadata = terraform_output(
        directory,
        "deployment_metadata"
    )

    if metadata["environment"] != environment:
        raise RuntimeError(
            "Terraform environment mismatch"
        )

    verify_account(metadata)

    registry = terraform_output(
        ROOT / "terraform/shared",
        "registry_metadata"
    )

    if registry["repository_arn"] != metadata["ecr_repository_arn"]:
        raise RuntimeError(
            "Shared ECR repository ARN mismatch"
        )

    if registry["aws_region"] != metadata["aws_region"]:
        raise RuntimeError(
            "Shared ECR region mismatch"
        )

    if registry["image_tag_mutability"] != "IMMUTABLE":
        raise RuntimeError(
            "Expected immutable ECR image tags"
        )

    instances = discover_instances(metadata)

    return {
        "source": "terraform-state-and-aws",
        "metadata": metadata,
        "registry": registry,
        "instance_count": len(instances),
        "instances": instances
    }


def main():
    parser = argparse.ArgumentParser(
        description="Discover deployment infrastructure"
    )

    parser.add_argument(
        "environment",
        choices=["dev", "qa", "prod"]
    )

    parser.add_argument(
        "--plan",
        help="Inspect a saved Terraform plan instead of live state"
    )

    parser.add_argument(
        "--require-instances",
        action="store_true",
        help="Fail live discovery when no running instances exist"
    )

    args = parser.parse_args()

    directory = ROOT / CONFIG["environments"][
        args.environment
    ]["terraform_directory"]

    if args.plan and args.require_instances:
        parser.error(
            "--require-instances cannot be used with --plan"
        )

    try:
        if args.plan:
            result = discover_plan(directory, args.plan)

        else:
            result = discover_live(
                directory,
                args.environment
            )

            if (
                args.require_instances
                and result["instance_count"] == 0
            ):
                raise RuntimeError(
                    "No eligible running instances found"
                )

        print(json.dumps(result, indent=2))

    except (RuntimeError, KeyError, TypeError, OSError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()

