
# Lightweight, unprivileged Nginx base image
FROM nginxinc/nginx-unprivileged:stable-alpine

# Image metadata
LABEL org.opencontainers.image.title="Multi-Environment Deployment Automation"
LABEL org.opencontainers.image.authors="Abhinav Gaikwad"
LABEL org.opencontainers.image.description="Multi-environment deployment dashboard"

# Temporarily switch to root for image setup
USER root

# Install runtime dependencies
RUN apk add --no-cache jq curl

# Remove default website and configuration
RUN rm -rf /usr/share/nginx/html/* \
    && rm -f /etc/nginx/conf.d/default.conf

# Copy application files
COPY --chown=101:101 index.html /usr/share/nginx/html/
COPY --chown=101:101 style.css /usr/share/nginx/html/
COPY --chown=101:101 app.js /usr/share/nginx/html/
COPY --chown=101:101 config.js /usr/share/nginx/html/
COPY --chown=101:101 404.html /usr/share/nginx/html/

# Copy Nginx configuration
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy runtime entrypoint
COPY entrypoint.sh /usr/local/bin/app-entrypoint.sh

# Configure required permissions
RUN chmod 755 /usr/local/bin/app-entrypoint.sh \
    && chown -R 101:101 /usr/share/nginx/html

# Default runtime variables
ENV APP_ENV=LOCAL \
    APP_VERSION=v1.0.0 \
    BUILD_NUMBER=local \
    GIT_COMMIT=unknown \
    CLOUD_PROVIDER="Local Machine" \
    AWS_REGION="Not Applicable"

# Run the application as a non-root user
USER 101:101

# Application port
EXPOSE 8080

# Container health check
HEALTHCHECK --interval=30s \
    --timeout=5s \
    --start-period=10s \
    --retries=3 \
    CMD curl -fsS http://127.0.0.1:8080/health || exit 1

# Generate runtime configuration and start Nginx
ENTRYPOINT ["/usr/local/bin/app-entrypoint.sh"]

