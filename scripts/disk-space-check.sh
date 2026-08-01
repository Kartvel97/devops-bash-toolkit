#!/bin/bash

# Check disk space
# Alert if disk usage exceeds threshold

MOUNTPOINT="${1:-/}"
WARNING_THRESHOLD="${2:-80}"
CRITICAL_THRESHOLD="${3:-90}"

# Get disk usage percentage
USAGE=$(df -h "$MOUNTPOINT" | tail -1 | awk '{print $5}' | sed 's/%//')

if [ -z "$USAGE" ]; then
    echo "ERROR: Failed to check disk space for $MOUNTPOINT"
    exit 1
fi

# Get disk info
TOTAL=$(df -h "$MOUNTPOINT" | tail -1 | awk '{print $2}')
USED=$(df -h "$MOUNTPOINT" | tail -1 | awk '{print $3}')
AVAILABLE=$(df -h "$MOUNTPOINT" | tail -1 | awk '{print $4}')

echo "Disk space check for $MOUNTPOINT:"
echo "  Total: $TOTAL"
echo "  Used: $USED"
echo "  Available: $AVAILABLE"
echo "  Usage: $USAGE%"

# Check thresholds
if [ "$USAGE" -ge "$CRITICAL_THRESHOLD" ]; then
    echo "CRITICAL: Disk usage is $USAGE% (threshold: $CRITICAL_THRESHOLD%)"
    exit 2
elif [ "$USAGE" -ge "$WARNING_THRESHOLD" ]; then
    echo "WARNING: Disk usage is $USAGE% (threshold: $WARNING_THRESHOLD%)"
    exit 1
else
    echo "OK: Disk usage is $USAGE%"
    exit 0
fi

