#!/bin/bash

# Automatic directory archiving
# Backups - standard DevOps task

SOURCE_DIR="${1:-/var/www/app}"
BACKUP_DIR="${2:-/backup}"
MIN_FREE_SPACE_MB="${3:-1024}"

if [ ! -d "$SOURCE_DIR" ]; then
    echo "ERROR: Source directory not found: $SOURCE_DIR"
    exit 1
fi

mkdir -p "$BACKUP_DIR"

# Check available disk space
AVAILABLE_MB=$(df -m "$BACKUP_DIR" | tail -1 | awk '{print $4}')
if [ "$AVAILABLE_MB" -lt "$MIN_FREE_SPACE_MB" ]; then
    echo "ERROR: Not enough disk space. Available: ${AVAILABLE_MB}MB, Required: ${MIN_FREE_SPACE_MB}MB"
    exit 1
fi

BACKUP_FILE="$BACKUP_DIR/app-$(date +%F).tar.gz"

echo "Creating backup: $BACKUP_FILE"
tar -czf "$BACKUP_FILE" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")"

if [ $? -eq 0 ]; then
    BACKUP_SIZE=$(du -h "$BACKUP_FILE" | cut -f1)
    echo "Backup created: $BACKUP_FILE (size: $BACKUP_SIZE)"
else
    echo "ERROR: Backup failed"
    exit 1
fi

