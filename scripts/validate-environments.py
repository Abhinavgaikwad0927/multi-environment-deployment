#!/usr/bin/env python3

import ipaddress
import json
import subprocess
import sys

from itertools import combinations
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def require(condition, message):
    if not condition:
        sys.exit(f"FAIL: {message}")

with (ROOT / "config/environments.json").open() as file:
    config = json.load(file)

environments = config["environments"]

require(
    set(environments) == {"dev", "qa", "prod"},
    "Unexpected environment configuration"
)

networks = {}
state_keys = set()

for name, env in environments.items():
    print(f"\nValidating {name.upper()}")

    terraform_dir = ROOT / env["terraform_directory"]
    inventory_dir = ROOT / env["ansible_inventory"]

    require(
        terraform_dir.is_dir(),
        f"{name}: Terraform directory missing"
    )

    require(
        inventory_dir.is_dir(),
        f"{name}: Ansible inventory directory missing"
    )

    for filename in [
        "versions.tf",
        "provider.tf",
        "variables.tf",
        "locals.tf",
        "main.tf",
        "outputs.tf",
        "terraform.tfvars.example"
    ]:
        path = terraform_dir / filename

        require(
            path.is_file() and path.stat().st_size > 0,
            f"{name}: Missing or empty {filename}"
        )

    require(
        env["application_environment"] == name.upper(),
        f"{name}: Incorrect application environment"
    )

    require(
        env["state_key"] == f"{name}/terraform.tfstate",
        f"{name}: Incorrect state key"
    )

    require(
        env["state_key"] not in state_keys,
        f"{name}: Duplicate state key"
    )

    state_keys.add(env["state_key"])

    networks[name] = ipaddress.ip_network(
        env["vpc_cidr"]
    )

    require(
        env["manual_approval"] == (name == "prod"),
        f"{name}: Incorrect approval configuration"
    )

    subprocess.run(
        [
            "terraform",
            f"-chdir={terraform_dir}",
            "validate"
        ],
        check=True
    )

    print(f"PASS: {name.upper()} configuration")

for first, second in combinations(networks, 2):
    require(
        not networks[first].overlaps(networks[second]),
        f"{first} and {second}: Overlapping CIDRs"
    )

    print(
        f"PASS: {first.upper()} and "
        f"{second.upper()} CIDRs do not overlap"
    )

require(
    config["aws_region"] == "ap-south-1",
    "Incorrect AWS region"
)

require(
    config["container_port"] == 8080,
    "Incorrect application port"
)

require(
    config["health_check_path"] == "/health",
    "Incorrect health check path"
)

print("\nALL ENVIRONMENT CONFIGURATION CHECKS PASSED")

