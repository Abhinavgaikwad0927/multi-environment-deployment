
#!/usr/bin/env python3

import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

CONFIG_FILE = ROOT / "config" / "environments.json"

parser = argparse.ArgumentParser(
    description="Read deployment environment configuration"
)

parser.add_argument(
    "environment",
    choices=["dev", "qa", "prod"]
)

parser.add_argument(
    "key",
    nargs="?",
    help="Optional environment configuration key"
)

args = parser.parse_args()

with CONFIG_FILE.open() as file:
    config = json.load(file)

environment = config["environments"][args.environment]

if args.key:
    if args.key not in environment:
        parser.error(f"Unknown configuration key: {args.key}")

    value = environment[args.key]

    if isinstance(value, (bool, dict, list)):
        print(json.dumps(value))
    else:
        print(value)
else:
    print(json.dumps(environment, indent=2))

