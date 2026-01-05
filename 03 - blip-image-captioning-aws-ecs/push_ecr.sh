#!/bin/bash

# repository name passed as first argument, default is 'blip-backend'
REPO_NAME=${1:-blip-backend}

# region name passed as second argument, default is 'us-east-1'
REGION_NAME=${2:-us-east-1}

# tag for the image
TAG=${3:-latest}

# ACCOUNT ID retrieval
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Starting
echo "[INFO] - Start auto-publishing to AWS ECR"

# Logging into AWS ECR
echo "[INFO] - Login to AWS ECR..."
aws ecr get-login-password --region $REGION_NAME | docker login --username AWS --password-stdin $ACCOUNT_ID.dkr.ecr.$REGION_NAME.amazonaws.com
echo "[INFO] - Successfully logged into AWS ECR"

# Check if ECR Repository exists and create it if it doesn't
echo "[INFO] - Checking if ECR Repository $REPO_NAME exists..."
if ! aws ecr describe-repositories --repository-names $REPO_NAME --region $REGION_NAME > /dev/null 2>&1; then
    echo "[INFO] - Creating ECR Repository $REPO_NAME in region $REGION_NAME"
    aws ecr create-repository --repository-name $REPO_NAME --region $REGION_NAME
else
    echo "[INFO] - ECR Repository $REPO_NAME already exists"
fi

# Build the Docker image (ensure this is run before tagging)
echo "[INFO] - Building Docker image $REPO_NAME:$TAG"
docker build -t $REPO_NAME:$TAG .

# Tag the Docker image for ECR
IMAGE=$ACCOUNT_ID.dkr.ecr.$REGION_NAME.amazonaws.com/$REPO_NAME:$TAG
echo "[INFO] - Tagging image $REPO_NAME:$TAG as $IMAGE"
docker tag $REPO_NAME:$TAG $IMAGE

# Push the image to ECR
echo "[INFO] - Pushing image $IMAGE"
docker push $IMAGE

# Ending
echo "[INFO] - Successfully pushed image to ECR Repository: $IMAGE"