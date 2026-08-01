#!/bin/bash

# Restore script
# Restore backups of Docker volumes, configurations, and application code

set -e

BACKUP_DIR="${BACKUP_DIR:-/opt/backups}"
FORCE="${FORCE:-false}"

if [ $# -eq 0 ]; then
    echo "Usage: $0 <backup_file.tar.gz> [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --volumes LIST          Restore specific volumes (space-separated)"
    echo "  --config-targets LIST   Restore configs: 'file.tar.gz:/path/to/dir' (space-separated)"
    echo "  --force                 Skip confirmation prompts"
    exit 1
fi

BACKUP_FILE="$1"
shift

# Parse additional arguments
RESTORE_VOLUMES=""
RESTORE_CONFIGS=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --volumes)
            RESTORE_VOLUMES="$2"
            shift 2
            ;;
        --config-targets)
            RESTORE_CONFIGS="$2"
            shift 2
            ;;
        --force)
            FORCE="true"
            shift
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

if [ ! -f "${BACKUP_FILE}" ]; then
    echo "Error: Backup file not found: ${BACKUP_FILE}"
    exit 1
fi

echo "[$(date +'%Y-%m-%d %H:%M:%S')] Starting restore..."

TEMP_DIR=$(mktemp -d)
echo "Extracting backup..."
tar xzf "${BACKUP_FILE}" -C "${TEMP_DIR}"

BACKUP_NAME=$(basename "${BACKUP_FILE}" .tar.gz)
BACKUP_PATH="${TEMP_DIR}/${BACKUP_NAME}"

if [ ! -d "${BACKUP_PATH}" ]; then
    echo "Error: Invalid backup structure"
    rm -rf "${TEMP_DIR}"
    exit 1
fi

# Show manifest if exists
if [ -f "${BACKUP_PATH}/manifest.json" ]; then
    echo ""
    echo "Backup manifest:"
    if command -v jq >/dev/null 2>&1; then
        cat "${BACKUP_PATH}/manifest.json" | jq .
    else
        cat "${BACKUP_PATH}/manifest.json"
    fi
    echo ""
fi

# Confirmation
if [ "$FORCE" != "true" ]; then
    read -p "Restore from this backup? This will overwrite current data. (yes/no): " confirm
    if [ "${confirm}" != "yes" ]; then
        echo "Restore cancelled"
        rm -rf "${TEMP_DIR}"
        exit 0
    fi
fi

echo "Stopping services..."
if [ -n "$COMPOSE_FILES" ]; then
    read -ra COMPOSE_ARRAY <<< "$COMPOSE_FILES"
    for compose_file in "${COMPOSE_ARRAY[@]}"; do
        if [ -f "$compose_file" ]; then
            cd "$(dirname "$compose_file")"
            docker-compose -f "$(basename "$compose_file")" down 2>/dev/null || true
        fi
    done
fi

# Restore Docker volumes
if [ -n "$RESTORE_VOLUMES" ]; then
    echo "Restoring Docker volumes..."
    read -ra VOLUME_ARRAY <<< "$RESTORE_VOLUMES"
    
    for volume in "${VOLUME_ARRAY[@]}"; do
        if [ -f "${BACKUP_PATH}/${volume}.tar.gz" ]; then
            echo "  Restoring volume: ${volume}"
            docker volume rm "${volume}" 2>/dev/null || true
            docker volume create "${volume}" 2>/dev/null || true
            docker run --rm \
                -v "${volume}":/target \
                -v "${BACKUP_PATH}":/backup:ro \
                alpine sh -c "cd /target && tar xzf /backup/${volume}.tar.gz"
        else
            echo "    Warning: Backup for volume ${volume} not found"
        fi
    done
fi

# Restore configurations
if [ -n "$RESTORE_CONFIGS" ]; then
    echo "Restoring configurations..."
    read -ra CONFIG_ARRAY <<< "$RESTORE_CONFIGS"
    
    for archive_path in "${CONFIG_ARRAY[@]}"; do
        IFS=':' read -r archive target_dir <<< "${archive_path}"
        if [ -f "${BACKUP_PATH}/${archive}" ]; then
            echo "  Restoring ${archive} to ${target_dir}"
            mkdir -p "${target_dir}"
            tar xzf "${BACKUP_PATH}/${archive}" -C "${target_dir}"
        else
            echo "    Warning: Config archive ${archive} not found"
        fi
    done
fi

# Restore docker-compose files
if [ -f "${BACKUP_PATH}/docker-compose.yml" ]; then
    echo "Restoring docker-compose files..."
    for compose_file in "${BACKUP_PATH}"/docker-compose*.yml; do
        if [ -f "$compose_file" ]; then
            compose_name=$(basename "$compose_file")
            target_dir="${TARGET_DIR:-/opt}"
            echo "  Found: ${compose_name}"
            echo "  Copy to target directory manually if needed"
        fi
    done
fi

# Restore application code
if [ -f "${BACKUP_PATH}/app_code.bundle" ] || [ -f "${BACKUP_PATH}/app_code.tar.gz" ]; then
    if [ "$FORCE" = "true" ] || echo "Restore application code? (yes/no): " && read confirm && [ "${confirm}" == "yes" ]; then
        echo "Restoring application code..."
        APP_DIR="${APP_CODE_DIR:-/opt/app}"
        
        if [ -f "${BACKUP_PATH}/app_code.bundle" ] && [ -d "$APP_DIR/.git" ]; then
            cd "$APP_DIR"
            git fetch "${BACKUP_PATH}/app_code.bundle" '*:*' 2>/dev/null || true
        elif [ -f "${BACKUP_PATH}/app_code.tar.gz" ]; then
            mkdir -p "$APP_DIR"
            tar xzf "${BACKUP_PATH}/app_code.tar.gz" -C "$APP_DIR"
        fi
    fi
fi

rm -rf "${TEMP_DIR}"

echo ""
echo "Restore completed!"
echo "Don't forget to restart your services:"
echo "  docker-compose up -d"

