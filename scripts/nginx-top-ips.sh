#!/bin/bash

# Logs: output top 5 IPs from Nginx logs
# Analyze traffic, DDoS, errors

LOG_FILE="${1:-/var/log/nginx/access.log}"

if [ ! -f "$LOG_FILE" ]; then
    echo "ERROR: Log file not found: $LOG_FILE"
    exit 1
fi

cat "$LOG_FILE" | awk '{print $1}' | sort | uniq -c | sort -nr | head -5

