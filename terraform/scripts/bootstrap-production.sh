#!/bin/bash

set -Eeuo pipefail

echo "======================================"
echo "Starting production application bootstrap"
echo "======================================"

: "${PROJECT_NAME:?PROJECT_NAME is required}"
: "${ECR_REPOSITORY_NAME:?ECR_REPOSITORY_NAME is required}"
: "${AWS_REGION:?AWS_REGION is required}"

if [[ "$APP_ENV" != "PROD" ]]; then
    echo "ERROR: Production environment required"
    exit 1
fi

RELEASE_PARAMETER="/${PROJECT_NAME}/prod/release"

CONTAINER_NAME="deployment-app"

# Retrieve AWS account identity

echo "[1/8] Discovering AWS account..."

ACCOUNT_ID=$(retry aws sts get-caller-identity \
    --region "$AWS_REGION" \
    --query Account \
    --output text)

ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

ECR_REPOSITORY_URL="${ECR_REGISTRY}/${ECR_REPOSITORY_NAME}"

# Retrieve approved release metadata

echo "[2/8] Retrieving approved release..."

RELEASE_JSON=$(retry aws ssm get-parameter \
    --region "$AWS_REGION" \
    --name "$RELEASE_PARAMETER" \
    --query Parameter.Value \
    --output text)

# Validate release metadata

echo "[3/8] Validating release metadata..."

RELEASE_ENV=$(jq -er '.environment | strings' <<< "$RELEASE_JSON")

APP_VERSION=$(jq -er '.version | strings' <<< "$RELEASE_JSON")

IMAGE_DIGEST=$(jq -er '.image_digest | strings' <<< "$RELEASE_JSON")

BUILD_NUMBER=$(jq -er '.build_number | strings' <<< "$RELEASE_JSON")

GIT_COMMIT=$(jq -er '.git_commit | strings' <<< "$RELEASE_JSON")

if [[ "$RELEASE_ENV" != "PROD" ]]; then
    echo "ERROR: Release environment mismatch"
    exit 1
fi

if [[ ! "$IMAGE_DIGEST" =~ ^sha256:[a-f0-9]{64}$ ]]; then
    echo "ERROR: Invalid image digest"
    exit 1
fi

if [[ ! "$APP_VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid application version"
    exit 1
fi

if [[ ! "$BUILD_NUMBER" =~ ^[0-9]+$ ]]; then
    echo "ERROR: Invalid build number"
    exit 1
fi

if [[ ! "$GIT_COMMIT" =~ ^[a-f0-9]{7,40}$ ]]; then
    echo "ERROR: Invalid Git commit"
    exit 1
fi

IMAGE_URI="${ECR_REPOSITORY_URL}@${IMAGE_DIGEST}"

# Authenticate Docker with ECR

echo "[4/8] Authenticating with ECR..."

DOCKER_CONFIG=$(mktemp -d)
export DOCKER_CONFIG

trap 'rm -rf "$DOCKER_CONFIG"' EXIT

ecr_login() {
    aws ecr get-login-password \
        --region "$AWS_REGION" |
    docker login \
        --username AWS \
        --password-stdin \
        "$ECR_REGISTRY"
}

retry ecr_login

# Pull the approved immutable image

echo "[5/8] Pulling approved image..."

retry docker pull "$IMAGE_URI"

docker image inspect "$IMAGE_URI" > /dev/null

# Start application container

echo "[6/8] Starting application container..."

if docker container inspect "$CONTAINER_NAME" \
    >/dev/null 2>&1; then

    echo "ERROR: Application container already exists"
    echo "Use the deployment or rollback workflow instead"
    exit 1

fi

docker run -d \
    --name "$CONTAINER_NAME" \
    --restart unless-stopped \
    --memory=256m \
    --cpus=1 \
    --cap-drop=ALL \
    --security-opt=no-new-privileges:true \
    -p 8080:8080 \
    -e APP_ENV="PROD" \
    -e APP_VERSION="$APP_VERSION" \
    -e BUILD_NUMBER="$BUILD_NUMBER" \
    -e GIT_COMMIT="$GIT_COMMIT" \
    -e CLOUD_PROVIDER="AWS" \
    -e AWS_REGION="$AWS_REGION" \
    "$IMAGE_URI"

# Verify application health

echo "[7/8] Checking application health..."

HEALTHY=false

for attempt in $(seq 1 30); do

    if curl -fsS \
        --connect-timeout 2 \
        --max-time 5 \
        http://127.0.0.1:8080/health |
        jq -e '.status == "healthy"' >/dev/null; then

        HEALTHY=true
        break

    fi

    echo "Waiting for application: attempt $attempt"

    sleep 5

done

if [[ "$HEALTHY" != "true" ]]; then

    echo "ERROR: Application health verification failed"

    docker logs --tail 50 "$CONTAINER_NAME" || true

    docker rm -f "$CONTAINER_NAME" || true

    exit 1

fi

# Record successfully deployed release

echo "[8/8] Recording deployment metadata..."

umask 027

jq -n \
    --arg environment "$APP_ENV" \
    --arg version "$APP_VERSION" \
    --arg image_digest "$IMAGE_DIGEST" \
    --arg image_uri "$IMAGE_URI" \
    --arg build_number "$BUILD_NUMBER" \
    --arg git_commit "$GIT_COMMIT" \
    --arg deployed_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    '{
        environment: $environment,
        version: $version,
        image_digest: $image_digest,
        image_uri: $image_uri,
        build_number: $build_number,
        git_commit: $git_commit,
        deployed_at: $deployed_at
    }' > /var/lib/deployment-app/current-release.json

touch /var/lib/deployment-app/application-ready

echo "======================================"
echo "Production application bootstrap completed"
echo "Version: $APP_VERSION"
echo "Image digest: $IMAGE_DIGEST"
echo "Application health: HEALTHY"
echo "======================================"

