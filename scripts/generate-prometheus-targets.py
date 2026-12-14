#!/usr/bin/env python3

import argparse
import ipaddress
import json
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]

DISCOVERY_SCRIPT = ROOT / "scripts/discover-infrastructure.py"

TARGET_FILE = (
    ROOT / "monitoring/prometheus/targets/node-exporter.json"
)

ENVIRONMENTS = {
    "dev": 1,
    "qa": 1,
    "prod": 2,
}

NODE_EXPORTER_PORT = 9100


def discover_instances(environment):

    result = subprocess.run(
        [
            sys.executable,
            str(DISCOVERY_SCRIPT),
            environment,
            "--require-instances",
        ],
        cwd=ROOT,
        capture_output=True,
        text=True,
        check=True,
    )

    data = json.loads(result.stdout)

    instances = data["instances"]

    expected = ENVIRONMENTS[environment]

    if len(instances) != expected:
        raise ValueError(
            f"{environment}: expected {expected} instances, "
            f"found {len(instances)}"
        )

    return instances


def generate_targets(environments):

    targets = []
    seen_addresses = set()
    seen_instances = set()

    for environment in environments:

        instances = discover_instances(environment)

        for instance in instances:

            instance_id = instance["instance_id"]
            private_ip = instance["private_ip"]
            availability_zone = instance["availability_zone"]

            address = ipaddress.ip_address(private_ip)

            if address.version != 4 or not address.is_private:
                raise ValueError(
                    f"Invalid private IPv4 address: {private_ip}"
                )

            target_address = (
                f"{private_ip}:{NODE_EXPORTER_PORT}"
            )

            if target_address in seen_addresses:
                raise ValueError(
                    f"Duplicate target: {target_address}"
                )

            if instance_id in seen_instances:
                raise ValueError(
                    f"Duplicate instance: {instance_id}"
                )

            seen_addresses.add(target_address)
            seen_instances.add(instance_id)

            targets.append(
                {
                    "targets": [target_address],
                    "labels": {
                        "environment": environment,
                        "instance": instance_id,
                        "availability_zone": availability_zone,
                        "service": "node-exporter",
                    },
                }
            )

    return targets


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--environments",
        nargs="*",
        choices=list(ENVIRONMENTS),
        required=True,
    )
    args = parser.parse_args()


    try:

        targets = generate_targets(args.environments)

        TARGET_FILE.parent.mkdir(
            parents=True,
            exist_ok=True,
        )

        temporary_file = TARGET_FILE.with_suffix(".tmp")

        temporary_file.write_text(
            json.dumps(targets, indent=2) + "\n",
            encoding="utf-8",
        )

        temporary_file.replace(TARGET_FILE)

        print("Prometheus targets generated successfully.")
        print(f"Total targets: {len(targets)}")
        print(f"Output: {TARGET_FILE.relative_to(ROOT)}")

        for target in targets:

            labels = target["labels"]

            print(
                f"{labels['environment'].upper()} | "
                f"{labels['instance']} | "
                f"{target['targets'][0]} | "
                f"{labels['availability_zone']}"
            )

    except subprocess.CalledProcessError as error:

        print(
            f"Infrastructure discovery failed: {error.stderr}",
            file=sys.stderr,
        )

        return 1

    except (ValueError, KeyError, OSError) as error:

        print(f"ERROR: {error}", file=sys.stderr)

        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
