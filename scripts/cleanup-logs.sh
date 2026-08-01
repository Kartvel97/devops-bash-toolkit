#!/bin/bash

# Clean logs older than 7 days
# Server maintenance automation

LOG_DIR="${1:-/var/log}"
DAYS="${2:-7}"

echo "Cleaning logs older than $DAYS days in $LOG_DIR"

find "$LOG_DIR" -type f -mtime +$DAYS -delete

echo "Done"

