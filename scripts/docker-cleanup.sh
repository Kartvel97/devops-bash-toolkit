#!/bin/bash

# Docker cleanup script
# Remove unused Docker images and containers

DRY_RUN="${DRY_RUN:-false}"

# Check if Docker is installed
if ! command -v docker >/dev/null 2>&1; then
    echo "ERROR: Docker is not installed"
    exit 1
fi

echo "Docker Cleanup Script"
echo "===================="
echo ""

# Show current Docker disk usage
echo "Current Docker disk usage:"
docker system df
echo ""

if [ "$DRY_RUN" = "true" ]; then
    echo "DRY RUN MODE - No changes will be made"
    echo ""
    
    echo "Would remove:"
    echo "  - Dangling images:"
    docker images -f "dangling=true" -q | wc -l
    echo "  - Stopped containers:"
    docker ps -a -f "status=exited" -q | wc -l
else
    # Remove dangling images
    echo "Removing dangling images..."
    DANGLING=$(docker images -f "dangling=true" -q)
    if [ -n "$DANGLING" ]; then
        docker rmi $DANGLING 2>/dev/null || echo "Some images could not be removed"
        echo "Done"
    else
        echo "No dangling images found"
    fi
    
    echo ""
    
    # Remove stopped containers
    echo "Removing stopped containers..."
    STOPPED=$(docker ps -a -f "status=exited" -q)
    if [ -n "$STOPPED" ]; then
        docker rm $STOPPED 2>/dev/null || echo "Some containers could not be removed"
        echo "Done"
    else
        echo "No stopped containers found"
    fi
    
    echo ""
    echo "Cleanup completed!"
    echo ""
    echo "Remaining Docker disk usage:"
    docker system df
fi

