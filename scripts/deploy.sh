#!/bin/bash

# Deployment script

set -e

APP_URL="${1:-http://localhost}"
HEALTH_CHECK_TIMEOUT="${2:-30}"

echo "Starting deployment..."

# Update code from git
echo "Pulling latest code..."
git pull

# Stop containers
echo "Stopping containers..."
docker-compose down

# Build and start again
echo "Building and starting containers..."
docker-compose up -d --build

# Wait for containers to start
echo "Waiting for containers to start..."
sleep 5

# Check health-check
echo "Checking application health..."
for i in $(seq 1 $HEALTH_CHECK_TIMEOUT); do
    if curl -s --head "$APP_URL" | grep -E "^(200|201|301|302)" > /dev/null; then
        echo "OK: Application is healthy"
        echo "Deployment completed!"
        exit 0
    fi
    echo "Waiting... ($i/$HEALTH_CHECK_TIMEOUT)"
    sleep 1
done

echo "WARNING: Health check failed, but deployment completed"
exit 1

