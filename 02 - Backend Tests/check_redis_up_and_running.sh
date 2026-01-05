#!/bin/bash
CONTAINER_NAME=${1:-redis-blip}

echo "[INFO] - Step 1: Verifying container '$CONTAINER_NAME' with docker ps -a..."

# Using --filter for accuracy and -q to get just the ID
RUNNING=$(docker ps -q --filter "name=$CONTAINER_NAME" --filter "status=running")

if [ -z "$RUNNING" ]; then
    echo "[ERROR] - Container '$CONTAINER_NAME' is not running or does not exist."
    docker ps -a --filter "name=$CONTAINER_NAME"     # List status for debugging
    exit 1
fi

echo "[INFO] - Container is UP."
echo "[INFO] - Step 2: Verifying Redis health inside container..."

# Check Redis responsiveness
if docker exec "$CONTAINER_NAME" redis-cli ping | grep -q "PONG"; then
    echo "[INFO] - SUCCESS: Redis is running and responding with PONG."
else
    echo "[ERROR] - Container is running, but Redis service is not responding."
fi