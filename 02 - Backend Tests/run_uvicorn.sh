#!/bin/bash

# --- Configuration ---
ENV_NAME=${1:-fargate}
PYTHON_VERSION=${2:-3.11}
APP_MODULE="main:app"

echo "[INFO] - Discovering system..."

# 1. Dynamically find the Conda Path
if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
    # Convert Windows C:\Users\Name to Git Bash /c/Users/Name
    # This avoids the empty $USER issue
    USER_HOME=$(cygpath "$USERPROFILE")
    CONDA_BASE="$USER_HOME/anaconda3"
else
    # Linux logic
    CONDA_BASE=$(conda info --base 2>/dev/null || echo "$HOME/anaconda3")
fi

CONDA_SH="$CONDA_BASE/etc/profile.d/conda.sh"

# 2. Verify and Source
if [ -f "$CONDA_SH" ]; then
    source "$CONDA_SH"
    echo "[INFO] - Conda initialized from $CONDA_BASE"
else
    echo "[ERROR] - Could not find conda.sh at $CONDA_SH"
    echo "Check if Anaconda is installed in your user folder."
    exit 1
fi

# 3. Check/Create Environment
if ! conda info --envs | awk '{print $1}' | grep -qx "$ENV_NAME"; then
    echo "[INFO] - Creating environment '$ENV_NAME'..."
    conda create -n "$ENV_NAME" python="$PYTHON_VERSION" -y
fi

# 4. Activate and Run Uvicorn
conda activate "$ENV_NAME"

echo "[INFO] - Starting Uvicorn..."
exec uvicorn "$APP_MODULE" --host 127.0.0.1 --port 8000 --reload