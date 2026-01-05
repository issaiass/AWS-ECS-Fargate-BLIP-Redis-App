#!/bin/bash
ENV_NAME=${1:-fargate}
PYTHON_VERSION=${2:-3.11}

echo "[INFO] - Discovering system environment..."

# Dynamically find the Conda Base Path
CONDA_BASE=$(conda info --base 2>/dev/null)

# Fallback for Git Bash if conda isn't in the PATH yet
if [ -z "$CONDA_BASE" ]; then
    if [ -d "/c/Users/$USER/anaconda3" ]; then
        CONDA_BASE="/c/Users/$USER/anaconda3"
    elif [ -d "$HOME/anaconda3" ]; then
        CONDA_BASE="$HOME/anaconda3"
    elif [ -d "$HOME/miniconda3" ]; then
        CONDA_BASE="$HOME/miniconda3"
    fi
fi

# Initialize Conda for the current shell session
if [ -f "$CONDA_BASE/etc/profile.d/conda.sh" ]; then
    source "$CONDA_BASE/etc/profile.d/conda.sh"
    echo "[INFO] - Conda initialized for $(whoami) from $CONDA_BASE"
else
    echo "[ERROR] - Could not find conda.sh. Please ensure Anaconda/Miniconda is installed."
    exit 1
fi

# Check/Create Environment
echo "[INFO] - Checking if environment '$ENV_NAME' exists..."

# Filter specifically for the environment name to avoid partial matches
if conda info --envs | awk '{print $1}' | grep -qx "$ENV_NAME"; then
    echo "[INFO] - Environment '$ENV_NAME' already exists."
else
    echo "[INFO] - Creating environment '$ENV_NAME' with Python $PYTHON_VERSION..."
    conda create -n "$ENV_NAME" python="$PYTHON_VERSION" -y
fi

# Activate
conda activate "$ENV_NAME"
echo "[INFO] - Environment '$ENV_NAME' is active."