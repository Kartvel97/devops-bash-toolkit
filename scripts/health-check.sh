#!/bin/bash

# Health-check website (availability check)
# Check if service is working

URL="${1:-https://example.com}"
TIMEOUT="${2:-5}"

# Check HTTP status (200, 301, 302 are considered OK)
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time "$TIMEOUT" --head "$URL" 2>/dev/null)

if [ -z "$HTTP_CODE" ]; then
    echo "DOWN (connection failed)"
    exit 1
fi

# Check successful response codes
if echo "$HTTP_CODE" | grep -E "^(200|201|301|302)" > /dev/null; then
    echo "OK (HTTP $HTTP_CODE)"
    exit 0
else
    echo "DOWN (HTTP $HTTP_CODE)"
    exit 1
fi

