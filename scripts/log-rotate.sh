#!/bin/bash

# Log rotation
# Manage log file size

LOG_FILE="${1:-/var/log/app.log}"
MAX_SIZE_MB="${2:-100}"
KEEP_FILES="${3:-5}"

if [ ! -f "$LOG_FILE" ]; then
    echo "ERROR: Log file not found: $LOG_FILE"
    exit 1
fi

# Check file size
SIZE_MB=$(du -m "$LOG_FILE" | cut -f1)

if [ "$SIZE_MB" -ge "$MAX_SIZE_MB" ]; then
    echo "Rotating log file (size: ${SIZE_MB}MB, max: ${MAX_SIZE_MB}MB)..."
    
    # Create archive copy with date
    ARCHIVE_FILE="${LOG_FILE}.$(date +%Y%m%d-%H%M%S)"
    cp "$LOG_FILE" "$ARCHIVE_FILE"
    
    # Clear original file
    > "$LOG_FILE"
    
    # Delete old archive files, keeping only the last N
    ls -t "${LOG_FILE}".* 2>/dev/null | tail -n +$((KEEP_FILES + 1)) | xargs -r rm -f
    
    echo "Log rotated: $ARCHIVE_FILE"
else
    echo "Log file size OK: ${SIZE_MB}MB (max: ${MAX_SIZE_MB}MB)"
fi

