
cat > scripts/infrastructure-lifecycle.sh <<'EOF'
#!/usr/bin/env bash

set -euo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

ACTION="${1:?Lifecycle action required}"
TARGET="${2:-}"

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

case "$ACTION" in

    DEPLOY)
        initialize

        PLAN=$(mktemp "$TF_DIR/deploy.XXXXXX")
        trap 'rm -f "$PLAN"' EXIT

        terraform -chdir="$TF_DIR" plan \
            -input=false \
            -lock-timeout=5m \
            -var-file="$CONFIG_DIR/$TARGET.tfvars" \
            -out="$PLAN"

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

        if [ "$TARGET" != "monitoring" ]; then
            ansible-playbook \
                -i "ansible/inventories/$TARGET/hosts.yml" \
                ansible/node-exporter.yml \
                -f 1
        else
            python scripts/generate-prometheus-targets.py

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

        terraform -chdir="$TF_DIR" state list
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
EOF

chmod +x scripts/infrastructure-lifecycle.sh

