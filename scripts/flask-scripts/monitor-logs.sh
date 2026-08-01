#!/bin/bash
# Real-time log monitoring script

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
MAIN_CONTAINER="${MAIN_CONTAINER:-app}"
MONITORING_CONTAINERS="${MONITORING_CONTAINERS:-prometheus grafana}"
LOG_LINES=20
REFRESH_INTERVAL=5

# Convert MONITORING_CONTAINERS string to array
IFS=' ' read -ra MONITORING_ARRAY <<< "$MONITORING_CONTAINERS"

# Function to print header
print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

# Function to check container status
check_container() {
    local container=$1
    if sudo docker ps --format "{{.Names}}" 2>/dev/null | grep -q "^${container}$"; then
        echo -e "${GREEN}✓${NC} Running"
    else
        echo -e "${RED}✗${NC} Not running"
    fi
}

# Function to show recent errors
show_errors() {
    local container=$1
    local lines=$2
    echo -e "\n${YELLOW}Recent errors:${NC}"
    sudo docker logs "$container" --tail 100 2>&1 | \
        grep -iE "error|fail|exception|critical" | \
        tail -"$lines" || echo "No errors found"
}

# Function to show logs
show_logs() {
    local container=$1
    local lines=$2
    echo -e "\n${GREEN}Recent logs (last $lines lines):${NC}"
    sudo docker logs "$container" --tail "$lines" 2>&1
}

# Main monitoring loop
monitor() {
    while true; do
        clear
        echo -e "${GREEN}=== Application Log Monitor ===${NC}"
        echo -e "Refreshing every ${REFRESH_INTERVAL}s (Ctrl+C to exit)"
        echo ""
        
        # Main Application
        print_header "Main Application"
        echo -e "Status: $(check_container $MAIN_CONTAINER)"
        show_logs "$MAIN_CONTAINER" "$LOG_LINES"
        show_errors "$MAIN_CONTAINER" 5
        
        # Monitoring Stack
        for container in "${MONITORING_ARRAY[@]}"; do
            if [ -n "$container" ]; then
                print_header "$(echo $container | tr '[:lower:]' '[:upper:]')"
                echo -e "Status: $(check_container $container)"
                show_logs "$container" 10
            fi
        done
        
        # System logs
        print_header "System Errors (last 5 minutes)"
        sudo journalctl --since "5 minutes ago" -p err --no-pager 2>/dev/null | tail -5 || echo "No system errors"
        
        # Resource usage
        print_header "Resource Usage"
        echo -e "${GREEN}Memory:${NC}"
        free -h | grep Mem
        echo -e "\n${GREEN}Disk:${NC}"
        df -h / | tail -1
        
        sleep "$REFRESH_INTERVAL"
    done
}

# Error search mode
search_errors() {
    local container=${1:-$MAIN_CONTAINER}
    local pattern=${2:-"error|fail|exception"}
    
    echo -e "${YELLOW}Searching for: $pattern${NC}"
    echo -e "${YELLOW}Container: $container${NC}\n"
    
    sudo docker logs "$container" 2>&1 | \
        grep -iE "$pattern" | \
        tail -50
}

# Follow mode
follow_logs() {
    local container=${1:-$MAIN_CONTAINER}
    echo -e "${GREEN}Following logs for: $container${NC}"
    echo -e "${YELLOW}Press Ctrl+C to exit${NC}\n"
    sudo docker logs "$container" -f
}

# Usage
usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Options:
    -m, --monitor          Monitor all containers (default)
    -f, --follow [CONTAINER]  Follow logs for specific container
    -s, --search [PATTERN]    Search for errors in logs
    -c, --container NAME      Container name (default: app)
    -h, --help             Show this help

Environment variables:
    MAIN_CONTAINER         Main application container name (default: app)
    MONITORING_CONTAINERS  Space-separated list of monitoring containers

Examples:
    $0                      # Monitor all containers
    $0 -f app               # Follow app logs
    $0 -s "timeout|504"     # Search for timeout errors
    $0 -c prometheus -f     # Follow Prometheus logs
    MAIN_CONTAINER=myapp MONITORING_CONTAINERS="prometheus grafana" $0
EOF
}

# Parse arguments
case "${1:-}" in
    -m|--monitor|"")
        monitor
        ;;
    -f|--follow)
        follow_logs "${2:-$MAIN_CONTAINER}"
        ;;
    -s|--search)
        search_errors "${3:-$MAIN_CONTAINER}" "${2:-error|fail|exception}"
        ;;
    -c|--container)
        if [ -z "${2:-}" ]; then
            echo "Error: Container name required"
            usage
            exit 1
        fi
        MAIN_CONTAINER="$2"
        shift 2
        case "${1:-}" in
            -f|--follow)
                follow_logs "$MAIN_CONTAINER"
                ;;
            -s|--search)
                search_errors "$MAIN_CONTAINER" "${2:-error|fail|exception}"
                ;;
            *)
                monitor
                ;;
        esac
        ;;
    -h|--help)
        usage
        ;;
    *)
        echo "Unknown option: $1"
        usage
        exit 1
        ;;
esac

