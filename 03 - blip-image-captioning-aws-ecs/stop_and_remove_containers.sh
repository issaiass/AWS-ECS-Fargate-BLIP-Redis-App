#!/bin/bash
REDIS_CONTAINER=${1:-redis-blip}
BACKEND_CONTAINER=${2:-blip-backend}

echo "[INFO] - Stopping Blip project containers..."

# List of containers to manage
CONTAINERS=($BACKEND_CONTAINER $REDIS_CONTAINER)

for CONTAINER in "${CONTAINERS[@]}"
do
    # Check if the container exists (using exact name match)
    if [ "$(docker ps -aq -f name=${CONTAINER}$)" ]; then
        echo "[INFO] - Processing $CONTAINER..."
        
        # Stop the container
        echo "[INFO] - Stopping..."
        docker stop $CONTAINER > /dev/null 2>&1
        
        # Remove the container
        echo "[INFO] - Removing..."
        docker rm $CONTAINER > /dev/null 2>&1
        echo "[INFO] - $CONTAINER cleared."
    else
        echo "[INFO] - $CONTAINER not found. Skipping."
    fi
done

echo "[INFO] - ---"
echo "[INFO] - All specified containers have been shut down."