#!/bin/bash

# Check DNS records
# Diagnose DNS issues

DOMAIN="${1:-example.com}"
RECORD_TYPE="${2:-A}"

echo "Checking DNS for $DOMAIN ($RECORD_TYPE record)..."

if command -v dig >/dev/null 2>&1; then
    dig +short "$DOMAIN" "$RECORD_TYPE"
    if [ $? -eq 0 ]; then
        echo "OK: DNS resolution successful"
    else
        echo "FAILED: DNS resolution failed"
        exit 1
    fi
elif command -v nslookup >/dev/null 2>&1; then
    nslookup -type="$RECORD_TYPE" "$DOMAIN"
    if [ $? -eq 0 ]; then
        echo "OK: DNS resolution successful"
    else
        echo "FAILED: DNS resolution failed"
        exit 1
    fi
else
    echo "ERROR: dig or nslookup not found"
    exit 1
fi

