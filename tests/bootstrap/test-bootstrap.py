#!/usr/bin/env python3

import base64
import json
import subprocess
import sys

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def require(condition, message):
    if not condition:
        sys.exit(f"FAIL: {message}")


def load_plan(environment):
    directory = ROOT / "terraform/environments" / environment

    return json.loads(
        subprocess.check_output([
            "terraform",
            f"-chdir={directory}",
            "show",
            "-json",
            f"{environment}.tfplan"
        ], text=True)
    )


def get_resources(plan):
    return {
        item["address"]: item["change"]["after"]
        for item in plan.get("resource_changes", [])
        if item.get("mode") == "managed"
        and item["change"]["after"] is not None
    }


for environment in ["dev", "qa", "prod"]:

    plan = load_plan(environment)

    resources = get_resources(plan)

    script = (
        ROOT / "tmp/bootstrap" /
        f"{environment}-user-data.sh"
    ).read_text()

    require(
        script.startswith("#!/bin/bash"),
        f"{environment}: Invalid shebang"
    )

    require(
        len(script.encode()) <= 16384,
        f"{environment}: User data exceeds EC2 limit"
    )

    require(
        f'APP_ENV="{environment.upper()}"' in script,
        f"{environment}: Incorrect environment"
    )

    require(
        "docker.io" in script,
        f"{environment}: Docker installation missing"
    )

    require(
        "amazon-ssm-agent" in script,
        f"{environment}: SSM configuration missing"
    )

    require(
        "runtime-ready" in script,
        f"{environment}: Runtime readiness marker missing"
    )

    subprocess.run(
        ["bash", "-n"],
        input=script,
        text=True,
        check=True
    )

    if environment == "prod":

        launch_template = resources[
            "module.autoscaling.aws_launch_template.this"
        ]

        encoded = launch_template["user_data"]

        require(
            bool(encoded),
            "Production launch template user data missing"
        )

        decoded = base64.b64decode(encoded).decode()

        require(
            "bootstrap completed" in decoded,
            "Production bootstrap missing"
        )

        require(
            "ssm get-parameter" in decoded,
            "Release parameter retrieval missing"
        )

        require(
            "docker pull" in decoded,
            "Production image pull missing"
        )

        require(
            "@${IMAGE_DIGEST}" in decoded,
            "Image digest deployment missing"
        )

        require(
            len(decoded.encode()) <= 16384,
            "Actual launch template exceeds user-data limit"
        )

        asg = resources[
            "module.autoscaling.aws_autoscaling_group.this"
        ]

        require(
            asg["min_size"] == 0
            and asg["desired_capacity"] == 0
            and asg["max_size"] == 0,
            "Production capacity must remain disabled"
        )

        require(
            asg["health_check_grace_period"] == 900,
            "Incorrect production grace period"
        )

        require(
            "aws_iam_role_policy.production_release"
            in resources,
            "Production release IAM policy missing"
        )

    else:

        instance = resources[
            "module.ec2.aws_instance.this"
        ]

        require(
            bool(instance.get("user_data")),
            f"{environment}: EC2 user data missing"
        )

        require(
            instance["user_data_replace_on_change"] is True,
            f"{environment}: User data replacement disabled"
        )

        require(
            "docker run" not in script,
            f"{environment}: Unexpected automatic deployment"
        )

    for resource in plan.get("resource_changes", []):
        require(
            "delete" not in resource["change"]["actions"],
            f"{environment}: Unexpected resource deletion"
        )

    print(f"PASS: {environment.upper()} bootstrap contract")

print("ALL BOOTSTRAP CONTRACT TESTS PASSED")

