#!/usr/bin/env python3

# Get JSON from API
# Monitoring, integrations

import requests
import sys

url = sys.argv[1] if len(sys.argv) > 1 else "https://api.ipify.org?format=json"

try:
    r = requests.get(url)
    r.raise_for_status()
    print(r.json())
except requests.exceptions.RequestException as e:
    print(f"ERROR: {e}")
    sys.exit(1)

