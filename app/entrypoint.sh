#!/bin/sh

set -eu

export APP_ENV="${APP_ENV:-LOCAL}"
export APP_VERSION="${APP_VERSION:-v1.0.0}"
export BUILD_NUMBER="${BUILD_NUMBER:-local}"
export GIT_COMMIT="${GIT_COMMIT:-unknown}"
export CLOUD_PROVIDER="${CLOUD_PROVIDER:-Local Machine}"
export AWS_REGION="${AWS_REGION:-Not Applicable}"
export DEPLOYMENT_TIME="${DEPLOYMENT_TIME:-$(date -u +%Y-%m-%dT%H:%M:%SZ)}"

case "$APP_ENV" in
    LOCAL|DEV|QA|PROD)
        ;;
    *)
        echo "ERROR: Invalid application environment."
        exit 1
        ;;
esac

echo "Generating runtime configuration..."

jq -n \
    --arg environment "$APP_ENV" \
    --arg version "$APP_VERSION" \
    --arg buildNumber "$BUILD_NUMBER" \
    --arg commit "$GIT_COMMIT" \
    --arg cloudProvider "$CLOUD_PROVIDER" \
    --arg region "$AWS_REGION" \
    --arg deploymentTime "$DEPLOYMENT_TIME" \
    '{
        environment: $environment,
        version: $version,
        buildNumber: $buildNumber,
        commit: $commit,
        cloudProvider: $cloudProvider,
        region: $region,
        deploymentTime: $deploymentTime
    }' > /tmp/app-config.json

{
    printf 'window.APP_CONFIG = '
    cat /tmp/app-config.json
    printf ';\n'
} > /usr/share/nginx/html/config.js

rm -f /tmp/app-config.json

echo "Environment: $APP_ENV"
echo "Application version: $APP_VERSION"
echo "Build number: $BUILD_NUMBER"
echo "Git commit: $GIT_COMMIT"

echo "Validating Nginx configuration..."
nginx -t

echo "Starting Nginx..."
exec nginx -g 'daemon off;'

