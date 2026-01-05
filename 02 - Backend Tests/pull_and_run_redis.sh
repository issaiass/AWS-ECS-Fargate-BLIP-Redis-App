#!/bin/bash
CONTAINER_NAME=${1:-redis-blip}

# Check if the container already exists
if [ "$(docker ps -aq -f name=${CONTAINER_NAME})" ]; then
    
    # If it exists, check if it's running
    if [ "$(docker ps -q -f name=${CONTAINER_NAME})" ]; then
        echo "Status: Container '${CONTAINER_NAME}' is already running."
    else
        echo "Status: Container '${CONTAINER_NAME}' exists but is stopped. Starting..."
        docker start ${CONTAINER_NAME}
    fi
else
    # If it doesn't exist, check for image and run
    echo "Status: Container not found. Checking image and starting..."
    docker run -d --name ${CONTAINER_NAME} -p 6379:6379 redis
fi