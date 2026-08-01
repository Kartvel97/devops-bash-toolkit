#!/bin/bash

# Check systemd service status
# Monitor service status

SERVICE="${1:-}"

if [ -z "$SERVICE" ]; then
    echo "Checking all services..."
    systemctl list-units --type=service --state=running | grep -E "\.service" | head -10
else
    if systemctl is-active --quiet "$SERVICE"; then
        echo "OK: Service $SERVICE is running"
        exit 0
    else
        echo "DOWN: Service $SERVICE is not running"
        systemctl status "$SERVICE" --no-pager -l | head -5
        exit 1
    fi
fi

