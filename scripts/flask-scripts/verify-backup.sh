#!/bin/bash
# Verify Backup Script
# Checks backup integrity and completeness

set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-/opt/backups}"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

if [ $# -eq 0 ]; then
    # Check latest backup
    LATEST_BACKUP=$(ls -t "${BACKUP_DIR}"/backup_*.tar.gz 2>/dev/null | head -1)
    if [ -z "${LATEST_BACKUP}" ]; then
        error "No backups found in ${BACKUP_DIR}"
        exit 1
    fi
    BACKUP_FILE="${LATEST_BACKUP}"
else
    BACKUP_FILE="$1"
fi

if [ ! -f "${BACKUP_FILE}" ]; then
    error "Backup file not found: ${BACKUP_FILE}"
    exit 1
fi

log "Verifying backup: ${BACKUP_FILE}"

# Check if file is readable and valid tar.gz
if ! tar tzf "${BACKUP_FILE}" >/dev/null 2>&1; then
    error "Backup file is corrupted or invalid"
    exit 1
fi

log "✓ Backup file is valid tar.gz"

# Extract and check manifest
TEMP_DIR=$(mktemp -d)
tar xzf "${BACKUP_FILE}" -C "${TEMP_DIR}" >/dev/null 2>&1

BACKUP_NAME=$(basename "${BACKUP_FILE}" .tar.gz)
BACKUP_PATH="${TEMP_DIR}/${BACKUP_NAME}"

if [ ! -f "${BACKUP_PATH}/manifest.json" ]; then
    warning "Manifest file not found"
else
    log "✓ Manifest file found"
    if command -v jq >/dev/null 2>&1; then
        log "Backup details:"
        cat "${BACKUP_PATH}/manifest.json" | jq .
    else
        cat "${BACKUP_PATH}/manifest.json"
    fi
fi

# Check components
log "Checking backup components..."

# List all volumes in backup
VOLUME_COUNT=$(ls "${BACKUP_PATH}"/*.tar.gz 2>/dev/null | grep -v "_config.tar.gz" | grep -v "app_code.tar.gz" | wc -l)
if [ "$VOLUME_COUNT" -gt 0 ]; then
    log "  Found $VOLUME_COUNT volume backup(s):"
    ls "${BACKUP_PATH}"/*.tar.gz 2>/dev/null | grep -v "_config.tar.gz" | grep -v "app_code.tar.gz" | while read vol; do
        log "    ✓ $(basename $vol)"
    done
else
    warning "  No volume backups found"
fi

# List all config backups
CONFIG_COUNT=$(ls "${BACKUP_PATH}"/*_config.tar.gz 2>/dev/null | wc -l)
if [ "$CONFIG_COUNT" -gt 0 ]; then
    log "  Found $CONFIG_COUNT config backup(s):"
    ls "${BACKUP_PATH}"/*_config.tar.gz 2>/dev/null | while read config; do
        log "    ✓ $(basename $config)"
    done
else
    warning "  No config backups found"
fi

# Check application code
if [ -f "${BACKUP_PATH}/app_code.bundle" ] || [ -f "${BACKUP_PATH}/app_code.tar.gz" ]; then
    log "  ✓ Application code backup found"
else
    warning "  ✗ Application code backup missing"
fi

# Cleanup
rm -rf "${TEMP_DIR}"

log "Verification completed!"

