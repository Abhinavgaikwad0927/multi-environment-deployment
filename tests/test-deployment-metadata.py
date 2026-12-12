#!/usr/bin/env python3

import json
import subprocess
import sys

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

REQUIRED_FIELDS = {
    "schema_version",
    "project_name",
    "environment",
    "aws_region",
    "account_id",
    "deployment_strategy",
    "management_method",
    "vpc_id",
    "public_subnet_ids",
    "private_subnet_ids",
    "instance_id",
    "public_ip",
    "private_ip",
    "instance_type",
    "ami_id",
    "security_group_id",
    "iam_role_arn",
    "iam_instance_profile_name",
    "ecr_repository_name",
    "ecr_repository_arn",
    "autoscaling_group_name",
    "launch_template_id",
    "alb_dns_name",
    "target_group_arn",
    "application_port",
    "application_url",
    "health_check_url",
    "manual_approval",
    "production_capacity_enabled"
}


def require(condition, message):
    if not condition:
        sys.exit(f"FAIL: {message}")


def read_plan(directory, filename):
    return json.loads(
        subprocess.check_output([
            "terraform",
            f"-chdir={directory}",
            "show",
            "-json",
            filename
        ], text=True)
    )


shared = read_plan(
    ROOT / "terraform/shared",
    "shared.tfplan"
)

registry_output = shared["output_changes"][
    "registry_metadata"
]

registry = registry_output["after"]

require(
    registry["image_tag_mutability"] == "IMMUTABLE",
    "ECR repository must use immutable tags"
)

require(
    registry["repository_name"]
    == "multi-environment-deployment-app",
    "Unexpected ECR repository"
)

print("PASS: Shared registry output contract")

ami_ids = set()
repository_arns = set()
account_ids = set()

for environment in ["dev", "qa", "prod"]:

    directory = ROOT / "terraform/environments" / environment

    plan = read_plan(
        directory,
        f"{environment}.tfplan"
    )

    output = plan["output_changes"][
        "deployment_metadata"
    ]

    metadata = output["after"]

    unknown = output.get("after_unknown", {})

    fields = set(metadata)

    if isinstance(unknown, dict):
        fields.update(unknown)

    require(
        REQUIRED_FIELDS.issubset(fields),
        f"{environment}: Missing output fields"
    )

    require(
        metadata["schema_version"] == 1,
        "Incorrect metadata schema version"
    )

    require(
        metadata["environment"] == environment,
        "Environment mismatch"
    )

    require(
        metadata["aws_region"] == "ap-south-1",
        "Region mismatch"
    )

    require(
        metadata["application_port"] == 8080,
        "Application port mismatch"
    )

    require(
        metadata["management_method"] == "ssm",
        "Management method mismatch"
    )

    require(
        metadata["manual_approval"] == (environment == "prod"),
        "Approval policy mismatch"
    )

    require(
        metadata["deployment_strategy"] == (
            "rolling" if environment == "prod"
            else "single-instance"
        ),
        "Deployment strategy mismatch"
    )

    require(
        metadata["ami_id"] is not None,
        "AMI must be pinned"
    )

    ami_ids.add(metadata["ami_id"])

    repository_arns.add(
        metadata["ecr_repository_arn"]
    )

    account_ids.add(
        metadata["account_id"]
    )

    if environment == "prod":
        require(
            metadata["production_capacity_enabled"] is False,
            "Production capacity must remain disabled"
        )

        require(
            metadata.get("public_ip") is None,
            "Production must not expose an instance public IP"
        )

    else:
        require(
            metadata.get("autoscaling_group_name") is None,
            "DEV and QA must not use an ASG"
        )

    for resource in plan.get("resource_changes", []):
        require(
            "delete" not in resource["change"]["actions"],
            f"{environment}: Unexpected deletion"
        )

    print(f"PASS: {environment.upper()} output contract")

require(
    len(ami_ids) == 1,
    "AMI mismatch across environments"
)

require(
    len(repository_arns) == 1,
    "ECR repository mismatch"
)

require(
    len(account_ids) == 1,
    "AWS account mismatch"
)

print("PASS: Identical AMI across environments")
print("PASS: Shared ECR repository configuration")
print("PASS: Consistent AWS account")
print("ALL DEPLOYMENT METADATA TESTS PASSED")

