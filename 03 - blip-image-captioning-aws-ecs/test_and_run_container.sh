#!/bin/bash

# redis-blip (redis) container
REDIS_CONTAINER=${1:-redis-blip}
REDIS_PORT_MAPPING="6379:6379"

# blip-backend container
BACKEND_IMAGE=${1:-blip-backend}
PORT_MAPPING="8000:8000"
REDIS_URL="host.docker.internal"

echo "[INFO] - Checking status of $REDIS_CONTAINER..."
# Check if Redis is running, stopped, or missing
RUNNING=$(docker inspect -f '{{.State.Running}}' $REDIS_CONTAINER 2>/dev/null)
if [ "$RUNNING" == "true" ]; then
    echo "[INFO] - $REDIS_CONTAINER is already running."
elif [ "$RUNNING" == "false" ]; then
    echo "[INFO] - $REDIS_CONTAINER is stopped. Starting it now..."
    docker run -d --name $REDIS_CONTAINER -p $REDIS_PORT_MAPPING redis
else
    echo "[INFO] - $REDIS_CONTAINER not found. Launching new Redis container..."
    # Launching redis on default port 6379
    docker run -d --name $REDIS_CONTAINER -p $REDIS_PORT_MAPPING redis
fi


# Remove existing backend container if it exists (prevents naming conflicts)
if [ "$(docker ps -aq -f name=$BACKEND_IMAGE)" ]; then
    echo "[INFO] - Removing old $BACKEND_IMAGE ..."
    docker rm -f $BACKEND_IMAGE
fi

# Run the backend container
echo "[INFO] - Starting $BACKEND_IMAGE..."
docker run -d \
  --name $BACKEND_IMAGE \
  -p $PORT_MAPPING \
  -e REDIS_HOST=$REDIS_URL \
  $BACKEND_IMAGE

# 4. Final Verification
if [ $? -eq 0 ]; then
    echo "[INFO] - Success! Backend is running at http://localhost:8000"
    echo "[INFO] - Connected to Redis at: $REDIS_URL"
else
    echo "[ERROR] - Failed to start the backend container."
    exit 1
fi