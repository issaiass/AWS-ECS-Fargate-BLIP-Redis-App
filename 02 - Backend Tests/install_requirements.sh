#!/bin/bash
ENV_NAME=${1:-fargate}
REQUIREMENTS_FILE=${2:-requirements.txt}

# Install requirements
if [ -f "$REQUIREMENTS_FILE" ]; then
    echo "[INFO] - Installing dependencies from $REQUIREMENTS_FILE..."
    pip install -r "$REQUIREMENTS_FILE"
else
    echo "[INFO] - No $REQUIREMENTS_FILE found. Skipping installation."
fi

echo "[INFO] - Done! To use the environment, run: conda activate $ENV_NAME"