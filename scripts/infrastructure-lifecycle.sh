#!/usr/bin/env bash

set -euo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ACTION="${1:?Lifecycle action required}"
TARGET="${2:-}"
EXCLUDE="${3:-}"

CONFIG_DIR="${HOME}/.multi-env-config"

export TF_IN_AUTOMATION=true
export TF_INPUT=false
export AWS_PAGER=""
export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

python3 scripts/verify-aws-account.py

case "$TARGET" in
    dev|qa|prod|monitoring) ;;
    *) echo "Invalid environment"; exit 1 ;;
esac

TF_DIR="$ROOT/terraform/environments/$TARGET"

initialize() {
    test -r "$CONFIG_DIR/$TARGET.tfvars"

    bash scripts/terraform-init.sh shared
    bash scripts/terraform-init.sh "$TARGET"
}

wait_for_runtime() {
    local instance="$1"
    local marker="$2"

    echo "Waiting for instance: $instance"

    aws ec2 wait instance-status-ok \
        --instance-ids "$instance"

    for attempt in $(seq 1 60); do
        status=$(aws ssm describe-instance-information \
            --filters "Key=InstanceIds,Values=$instance" \
            --query 'InstanceInformationList[0].PingStatus' \
            --output text)

        if [ "$status" = "Online" ]; then
            break
        fi

        sleep 10
    done

    [ "$status" = "Online" ]

    for attempt in $(seq 1 60); do
        if ansible all \
            -i "${instance}," \
            -e "ansible_connection=amazon.aws.aws_ssm" \
            -e "ansible_aws_ssm_region=$AWS_REGION" \
            -e "ansible_aws_ssm_bucket_name=$SSM_BUCKET" \
            -e "ansible_python_interpreter=/usr/bin/python3" \
            -b -f 1 \
            -m command \
            -a "test -f $marker"; then

            echo "Runtime ready: $instance"
            return 0
        fi

        sleep 10
    done

    echo "Runtime readiness timed out: $instance"
    return 1
}

monitoring_membership() {
    ACTIVE=$(bash scripts/active-environments.sh applications "$EXCLUDE")

    export TF_VAR_active_environments

    TF_VAR_active_environments=$(printf '%s\n' "$ACTIVE" |
        jq -Rsc 'split("\n") | map(select(length > 0))')
}

case "$ACTION" in

    DEPLOY)
        initialize

        if [ "$TARGET" = "monitoring" ]; then
            monitoring_membership
        fi

        PLAN=$(mktemp "${TMPDIR:-/tmp}/multi-env-deploy.XXXXXX")
        trap 'rm -f "$PLAN"' EXIT

        terraform -chdir="$TF_DIR" plan \
            -input=false \
            -lock-timeout=5m \
            -var-file="$CONFIG_DIR/$TARGET.tfvars" \
            -out="$PLAN"

        if [ "$TARGET" = "monitoring" ] &&
           [ -n "$EXCLUDE" ]; then

            echo "Validating selective monitoring detachment"

            terraform -chdir="$TF_DIR" show -json "$PLAN" |
                jq -e --arg env "$EXCLUDE" '
                [
                    .resource_changes[]? |
                    select(.mode == "managed") |
                    select(.change.actions != ["no-op"]) |
                    select(
                        (
                            .change.actions == ["delete"] and
                            (
                                (
                                    .type == "aws_vpc_peering_connection" or
                                    .type == "aws_route" or
                                    .type == "aws_vpc_security_group_ingress_rule"
                                ) and
                                (.address | test(
                                    "\\[\"" + $env + "(-[0-9]+)?\"\\]$"
                                ))
                            )
                        ) | not
                    )
                ] |
                if length == 0 then
                    true
                else
                    error("Unexpected monitoring changes: " +
                          (map(.address) | join(", ")))
                end
                '

            echo "Monitoring detachment plan approved by safety guard"
        fi

        terraform -chdir="$TF_DIR" apply \
            -input=false \
            -lock-timeout=5m \
            "$PLAN"
        ;;

    CONFIGURE)
        initialize

        if [ "$TARGET" = "monitoring" ]; then

            INSTANCE=$(terraform -chdir="$TF_DIR" \
                output -raw instance_id)

            wait_for_runtime \
                "$INSTANCE" \
                /var/lib/monitoring/runtime-ready

        else

            INSTANCE_IDS=$(terraform -chdir="$TF_DIR" \
                output -json instance_ids | jq -er '.[]')

            for instance in $INSTANCE_IDS; do
                wait_for_runtime \
                    "$instance" \
                    /var/lib/deployment-app/runtime-ready
            done

            mkdir -p "ansible/inventories/$TARGET"

            python scripts/generate-inventory.py \
                "$TARGET" \
                --ssm-bucket "$SSM_BUCKET" \
                > "ansible/inventories/$TARGET/hosts.tmp"

            mv "ansible/inventories/$TARGET/hosts.tmp" \
               "ansible/inventories/$TARGET/hosts.yml"

            ansible-playbook \
                -i "ansible/inventories/$TARGET/hosts.yml" \
                ansible/configure.yml \
                -f 1
        fi
        ;;

    MONITOR)
        initialize

        if [ "$TARGET" = "monitoring" ]; then
            monitoring_membership
        fi

        if [ "$TARGET" != "monitoring" ]; then

            mkdir -p "ansible/inventories/$TARGET"

            python scripts/generate-inventory.py \
                "$TARGET" \
                --ssm-bucket "$SSM_BUCKET" \
                > "ansible/inventories/$TARGET/hosts.tmp"

            mv "ansible/inventories/$TARGET/hosts.tmp" \
               "ansible/inventories/$TARGET/hosts.yml"

            ansible-playbook \
                -i "ansible/inventories/$TARGET/hosts.yml" \
                ansible/node-exporter.yml \
                -f 1
        else
            python scripts/generate-prometheus-targets.py \
                --environments $ACTIVE

            jq 'map(
                .targets |= map(
                    "http://" + sub(":9100$"; ":8080") + "/health"
                ) |
                .labels.service = "application"
            )' monitoring/prometheus/targets/node-exporter.json \
                > monitoring/prometheus/targets/blackbox.json

            INSTANCE=$(terraform -chdir="$TF_DIR" \
                output -raw instance_id)

            ansible-playbook \
                -i "${INSTANCE}," \
                ansible/deploy-monitoring.yml \
                -e "ansible_connection=amazon.aws.aws_ssm" \
                -e "ansible_aws_ssm_region=$AWS_REGION" \
                -e "ansible_aws_ssm_bucket_name=$SSM_BUCKET" \
                -e "ansible_python_interpreter=/usr/bin/python3" \
                -f 1
        fi
        ;;

    DESTROY_PLAN)
        initialize

        terraform -chdir="$TF_DIR" plan \
            -destroy \
            -input=false \
            -lock-timeout=5m \
            -var-file="$CONFIG_DIR/$TARGET.tfvars" \
            -out=lifecycle-destroy.tfplan
        ;;

    DESTROY_APPLY)
        initialize

        test -f "$TF_DIR/lifecycle-destroy.tfplan"

        terraform -chdir="$TF_DIR" apply \
            -input=false \
            -lock-timeout=5m \
            lifecycle-destroy.tfplan

        rm -f "$TF_DIR/lifecycle-destroy.tfplan"

        REMAINING=$(terraform -chdir="$TF_DIR" state list)

        MANAGED=$(printf '%s\n' "$REMAINING" |
            grep -vE '(^|\.)data\.' || true)

        if [ -n "$MANAGED" ]; then
            echo "ERROR: Terraform-managed resources remain"
            printf '%s\n' "$MANAGED"
            exit 1
        fi

        echo "SUCCESS: No managed workload resources remain in $TARGET state"
        ;;

    URLS)
        initialize

        if [ "$TARGET" = "monitoring" ]; then

            INSTANCE=$(terraform -chdir="$TF_DIR" \
                output -raw instance_id)

            echo ""
            echo "========================================"
            echo "MONITORING SERVICES"
            echo "========================================"
            echo "Monitoring Instance: $INSTANCE"
            echo ""

            echo "Grafana: http://localhost:13000"
            echo "Prometheus: http://localhost:19090"
            echo "Prometheus Targets: http://localhost:19090/targets"
            echo "Alertmanager: http://localhost:19093"
            echo ""

            print_tunnel() {
                local name="$1"
                local remote_port="$2"
                local local_port="$3"

                echo "----- $name SSM Tunnel -----"

                printf '%s\n' \
                    "aws ssm start-session --target $INSTANCE --document-name AWS-StartPortForwardingSession --parameters '{\"portNumber\":[\"$remote_port\"],\"localPortNumber\":[\"$local_port\"]}' --region $AWS_REGION"

                echo ""
            }

            print_tunnel Grafana 3000 13000
            print_tunnel Prometheus 9090 19090
            print_tunnel Alertmanager 9093 19093

        else

            URL=$(terraform -chdir="$TF_DIR" \
                output -raw application_url)

            HEALTH_URL=$(terraform -chdir="$TF_DIR" \
                output -raw health_check_url)

            ENV_NAME=$(echo "$TARGET" | tr '[:lower:]' '[:upper:]')

            echo ""
            echo "========================================"
            echo "$ENV_NAME APPLICATION"
            echo "========================================"
            echo "Application URL: $URL"
            echo "Health URL: $HEALTH_URL"
            echo ""

        fi
        ;;

    STATUS)
        initialize

        echo "===== $TARGET Terraform state ====="

        terraform -chdir="$TF_DIR" state list
        ;;

    *)
        echo "Unsupported action: $ACTION"
        exit 1
        ;;
esac
