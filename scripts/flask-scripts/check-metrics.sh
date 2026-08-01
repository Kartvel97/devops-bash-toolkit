#!/bin/bash

# Check metrics collection script
# Check if application metrics are being collected

APP_NAME="${APP_NAME:-app}"
APP_PORT="${APP_PORT:-5000}"
APP_NETWORK="${APP_NETWORK:-monitoring}"
PROMETHEUS_PORT="${PROMETHEUS_PORT:-9090}"

echo "Checking metrics collection for $APP_NAME..."
echo ""

echo "1. Checking if $APP_NAME container is in $APP_NETWORK network:"
if command -v docker >/dev/null 2>&1; then
    docker network inspect "$APP_NETWORK" 2>/dev/null | grep -A 5 "$APP_NAME" || echo "$APP_NAME not found in $APP_NETWORK network"
else
    echo "Docker not found"
fi
echo ""

echo "2. Checking if Prometheus can reach $APP_NAME:"
if docker ps --format "{{.Names}}" | grep -q "^prometheus$"; then
    docker exec prometheus wget -qO- "http://${APP_NAME}:${APP_PORT}/metrics" 2>/dev/null | head -20 || echo "Prometheus cannot reach ${APP_NAME}:${APP_PORT}/metrics"
else
    echo "Prometheus container not found"
fi
echo ""

echo "3. Checking Prometheus targets:"
if curl -s "http://localhost:${PROMETHEUS_PORT}/api/v1/targets" >/dev/null 2>&1; then
    curl -s "http://localhost:${PROMETHEUS_PORT}/api/v1/targets" | grep -A 10 "$APP_NAME" || echo "$APP_NAME target not found in Prometheus"
else
    echo "Cannot reach Prometheus on port $PROMETHEUS_PORT"
fi
echo ""

echo "4. Checking if metrics endpoint works:"
if curl -s "http://localhost:${APP_PORT}/metrics" >/dev/null 2>&1; then
    curl -s "http://localhost:${APP_PORT}/metrics" | head -20 || echo "Cannot reach metrics endpoint"
else
    echo "Cannot reach ${APP_NAME} on port $APP_PORT"
fi
echo ""

echo "5. Checking available metrics in Prometheus:"
if curl -s "http://localhost:${PROMETHEUS_PORT}/api/v1/label/__name__/values" >/dev/null 2>&1; then
    METRIC_COUNT=$(curl -s "http://localhost:${PROMETHEUS_PORT}/api/v1/label/__name__/values" | grep -o "\"${APP_NAME}" | wc -l)
    if [ "$METRIC_COUNT" -gt 0 ]; then
        echo "Found $METRIC_COUNT metrics with prefix '${APP_NAME}'"
        curl -s "http://localhost:${PROMETHEUS_PORT}/api/v1/label/__name__/values" | grep -i "${APP_NAME}" | head -10
    else
        echo "No metrics found for $APP_NAME"
    fi
else
    echo "Cannot reach Prometheus API"
fi
echo ""

echo "If metrics are missing, try making some requests to the application:"
echo "   curl http://localhost:${APP_PORT}/"
echo "   curl http://localhost:${APP_PORT}/health"
echo "   Then check again: curl http://localhost:${APP_PORT}/metrics"

