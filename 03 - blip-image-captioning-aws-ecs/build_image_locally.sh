#!/bin/bash

# Define variables
IMAGE_NAME=${1:-blip-backend}
TAG=${2:-latest}

echo "[INFO] - Starting build for ${IMAGE_NAME}..."

# Build the Docker image
docker build -t ${IMAGE_NAME}:${TAG} -t ${IMAGE_NAME}:${TAG} .

# Check if the build was successful
if [ $? -eq 0 ]; then
    echo "[INFO] - Build finished successfully!"
    echo "[INFO] - Images created:"
    echo "[INFO] - ${IMAGE_NAME}:${TAG}"
else
    echo "[ERROR] - Build failed. Please check the logs above."
    exit 1
fi