#!/bin/bash

# Send email alert
# Simple email notification script

TO="${1:-admin@example.com}"
SUBJECT="${2:-Alert}"
MESSAGE="${3:-Default alert message}"

# Check if mail command is available
if ! command -v mail >/dev/null 2>&1; then
    echo "ERROR: mail command not found"
    echo "Install it with: sudo apt-get install mailutils (Debian/Ubuntu)"
    echo "or: sudo yum install mailx (CentOS/RHEL)"
    exit 1
fi

# Send email
echo "$MESSAGE" | mail -s "$SUBJECT" "$TO"

if [ $? -eq 0 ]; then
    echo "Email sent successfully to $TO"
    exit 0
else
    echo "ERROR: Failed to send email"
    exit 1
fi

