#!/bin/bash

# Backup script
# Create backups of Docker volumes, configurations, and application code

set -e

BACKUP_DIR="${BACKUP_DIR:-/opt/backups}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="backup_${TIMESTAMP}"
BACKUP_PATH="${BACKUP_DIR}/${BACKUP_NAME}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"

# Configuration via environment variables
VOLUMES="${DOCKER_VOLUMES:-}"  # Space-separated list: "vol1 vol2 vol3"
CONFIG_DIRS="${CONFIG_DIRS:-}"  # Space-separated list: "/opt/app1 /opt/app2"
COMPOSE_FILES="${COMPOSE_FILES:-}"  # Space-separated list: "/opt/app1/docker-compose.yml"
APP_CODE_DIR="${APP_CODE_DIR:-}"  # Application code directory to backup
S3_BUCKET="${S3_BUCKET:-}"  # Optional S3 bucket for backup upload

echo "[$(date +'%Y-%m-%d %H:%M:%S')] Starting backup..."

mkdir -p "${BACKUP_PATH}"

# Backup Docker volumes
if [ -n "$VOLUMES" ]; then
    echo "Backing up Docker volumes..."
    read -ra VOLUME_ARRAY <<< "$VOLUMES"
    
    for volume in "${VOLUME_ARRAY[@]}"; do
        if command -v docker > /dev/null 2>&1 && docker volume inspect "${volume}" >/dev/null 2>&1; then
            echo "  Backing up volume: ${volume}"
            docker run --rm \
                -v "${volume}":/source:ro \
                -v "${BACKUP_PATH}":/backup \
                alpine tar czf "/backup/${volume}.tar.gz" -C /source . 2>/dev/null || \
                echo "    Warning: Failed to backup volume ${volume}"
        else
            echo "    Warning: Volume ${volume} not found or Docker not available"
        fi
    done
fi

# Backup configuration directories
if [ -n "$CONFIG_DIRS" ]; then
    echo "Backing up configurations..."
    read -ra CONFIG_ARRAY <<< "$CONFIG_DIRS"
    
    for dir in "${CONFIG_ARRAY[@]}"; do
        if [ -d "${dir}" ]; then
            dir_name=$(basename "${dir}")
            echo "  Backing up: ${dir}"
            tar czf "${BACKUP_PATH}/${dir_name}_config.tar.gz" -C "$(dirname "${dir}")" "${dir_name}" 2>/dev/null || \
                echo "    Warning: Failed to backup ${dir}"
        else
            echo "    Warning: Directory ${dir} not found"
        fi
    done
fi

# Backup docker-compose files
if [ -n "$COMPOSE_FILES" ]; then
    echo "Backing up docker-compose files..."
    read -ra COMPOSE_ARRAY <<< "$COMPOSE_FILES"
    
    for compose_file in "${COMPOSE_ARRAY[@]}"; do
        if [ -f "${compose_file}" ]; then
            compose_name=$(basename "${compose_file}")
            echo "  Backing up: ${compose_file}"
            cp "${compose_file}" "${BACKUP_PATH}/${compose_name}"
        else
            echo "    Warning: File ${compose_file} not found"
        fi
    done
fi

# Backup application code
if [ -n "$APP_CODE_DIR" ] && [ -d "$APP_CODE_DIR" ]; then
    echo "Backing up application code..."
    cd "$APP_CODE_DIR"
    if [ -d ".git" ]; then
        if command -v git > /dev/null 2>&1; then
            echo "  Creating git bundle..."
            git bundle create "${BACKUP_PATH}/app_code.bundle" --all 2>/dev/null || {
                echo "    Warning: Git bundle failed, creating tar archive..."
                tar czf "${BACKUP_PATH}/app_code.tar.gz" \
                    --exclude='.git' \
                    --exclude='venv' \
                    --exclude='__pycache__' \
                    --exclude='node_modules' \
                    --exclude='.env' \
                    . 2>/dev/null || echo "    Warning: Failed to backup application code"
            }
        else
            echo "    Warning: Git not available, creating tar archive..."
            tar czf "${BACKUP_PATH}/app_code.tar.gz" \
                --exclude='.git' \
                --exclude='venv' \
                --exclude='__pycache__' \
                --exclude='node_modules' \
                --exclude='.env' \
                . 2>/dev/null || echo "    Warning: Failed to backup application code"
        fi
    else
        echo "  Creating tar archive..."
        tar czf "${BACKUP_PATH}/app_code.tar.gz" \
            --exclude='venv' \
            --exclude='__pycache__' \
            --exclude='node_modules' \
            --exclude='.env' \
            . 2>/dev/null || echo "    Warning: Failed to backup application code"
    fi
fi

# Create backup manifest
echo "Creating backup manifest..."
cat > "${BACKUP_PATH}/manifest.json" <<EOF
{
    "timestamp": "${TIMESTAMP}",
    "backup_date": "$(date -Iseconds)",
    "hostname": "$(hostname)",
    "volumes": "${VOLUMES:-none}",
    "config_dirs": "${CONFIG_DIRS:-none}",
    "compose_files": "${COMPOSE_FILES:-none}",
    "app_code_dir": "${APP_CODE_DIR:-none}"
}
EOF

# Compress backup
echo "Compressing backup..."
cd "${BACKUP_DIR}"
tar czf "${BACKUP_NAME}.tar.gz" "${BACKUP_NAME}"
rm -rf "${BACKUP_NAME}"

BACKUP_FILE="${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"
BACKUP_SIZE=$(du -h "${BACKUP_FILE}" | cut -f1)

echo "Backup completed: ${BACKUP_FILE} (${BACKUP_SIZE})"

# Upload to S3 if configured
if [ -n "${S3_BUCKET}" ] && command -v aws >/dev/null 2>&1; then
    echo "Uploading to S3: ${S3_BUCKET}"
    S3_KEY="backups/${BACKUP_NAME}.tar.gz"
    if aws s3 cp "${BACKUP_FILE}" "s3://${S3_BUCKET}/${S3_KEY}" 2>/dev/null; then
        echo "Uploaded to S3: s3://${S3_BUCKET}/${S3_KEY}"
    else
        echo "S3 upload failed, backup saved locally only"
    fi
fi

# Cleanup old backups
echo "Cleaning up old backups..."
find "${BACKUP_DIR}" -name "backup_*.tar.gz" -type f -mtime +${RETENTION_DAYS} -delete

echo "Done!"

