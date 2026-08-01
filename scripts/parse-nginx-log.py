#!/usr/bin/env python3

# Parse Nginx log
# Log analysis, investigations

import sys

log_file = sys.argv[1] if len(sys.argv) > 1 else "/var/log/nginx/access.log"
top_n = int(sys.argv[2]) if len(sys.argv) > 2 else 5

ips = {}

try:
    with open(log_file) as f:
        for line in f:
            parts = line.split()
            if len(parts) > 0:
                ip = parts[0]
                ips[ip] = ips.get(ip, 0) + 1

    # Output top IPs
    sorted_ips = sorted(ips.items(), key=lambda x: x[1], reverse=True)[:top_n]
    
    print(f"Top {top_n} IP addresses:")
    for ip, count in sorted_ips:
        print(f"  {ip}: {count} requests")

except FileNotFoundError:
    print(f"ERROR: Log file not found: {log_file}")
    sys.exit(1)
except Exception as e:
    print(f"ERROR: {e}")
    sys.exit(1)

