#!/usr/bin/env python3

# Health-check service (port)
# Check service availability by port

import socket
import sys

host = sys.argv[1] if len(sys.argv) > 1 else "localhost"
port = int(sys.argv[2]) if len(sys.argv) > 2 else 80

s = socket.socket()

try:
    if s.connect_ex((host, port)) == 0:
        print("OK")
        sys.exit(0)
    else:
        print("DOWN")
        sys.exit(1)
except Exception as e:
    print(f"ERROR: {e}")
    sys.exit(1)
finally:
    s.close()

