#!/usr/bin/env bash

set -euo pipefail

ENVIRONMENT="${1:?Environment is required}"
IMAGE_DIGEST="${2:?Image digest is required}"
APP_VERSION="${3:?Application version is required}"
RELEASE_BUILD="${4:?Original build number is required}"
RELEASE_COMMIT="${5:?Original Git commit is required}"

case "$ENVIRONMENT" in
    dev|qa|prod) ;;
    *)
        echo "ERROR: Invalid environment"
        exit 1
        ;;
esac

if [[ ! "$IMAGE_DIGEST" =~ ^sha256:[a-f0-9]{64}$ ]]; then
    echo "ERROR: Invalid image digest"
    exit 1
fi

: "${SSM_BUCKET:?SSM_BUCKET is required}"

REPOSITORY="multi-environment-deployment-app"

echo "Validating AWS account..."
python scripts/verify-aws-account.py

echo "Validating rollback image in ECR..."
aws ecr describe-images \
    --repository-name "$REPOSITORY" \
    --image-ids "imageDigest=$IMAGE_DIGEST" \
    --output json

echo "Initializing Terraform..."
bash scripts/terraform-init.sh shared
bash scripts/terraform-init.sh "$ENVIRONMENT"

echo "Generating Ansible inventory..."
INVENTORY="ansible/inventories/$ENVIRONMENT"

mkdir -p "$INVENTORY"

python scripts/generate-inventory.py \
    "$ENVIRONMENT" \
    --ssm-bucket "$SSM_BUCKET" \
    > "$INVENTORY/hosts.tmp"

mv "$INVENTORY/hosts.tmp" "$INVENTORY/hosts.yml"

echo "Starting rollback..."
echo "Environment: $ENVIRONMENT"
echo "Version: $APP_VERSION"
echo "Image: $IMAGE_DIGEST"

export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

ansible-playbook \
    -i "$INVENTORY/hosts.yml" \
    ansible/deploy.yml \
    -f 1 \
    -e "image_digest=$IMAGE_DIGEST" \
    -e "app_version=$APP_VERSION" \
    -e "build_number=$RELEASE_BUILD" \
    -e "git_commit=$RELEASE_COMMIT"

echo "Verifying application..."

APP_URL=$(terraform \
    -chdir="terraform/environments/$ENVIRONMENT" \
    output -raw application_url)

if [[ "$ENVIRONMENT" == "prod" ]]; then

    TARGET_GROUP_ARN=$(terraform \
        -chdir=terraform/environments/prod \
        output -raw target_group_arn)

    aws elbv2 wait target-in-service \
        --target-group-arn "$TARGET_GROUP_ARN"

    aws elbv2 describe-target-health \
        --target-group-arn "$TARGET_GROUP_ARN" \
        --output table
fi

ENV_UPPER=$(echo "$ENVIRONMENT" | tr '[:lower:]' '[:upper:]')

bash scripts/smoke-test.sh \
    "$APP_URL" "$ENV_UPPER" "$APP_VERSION"

echo "Rollback completed successfully."
echo "Application URL: $APP_URL"
