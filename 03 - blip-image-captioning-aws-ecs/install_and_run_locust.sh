#!/bin/bash
LOCUST_CMD=${1:-locust}
ENV_NAME=${2:-fargate}
LOCUST_FILE=${3:-locustfile.py}
TARGET_HOST=${4:-http://blip-load-balancer-##########.us-east-1.elb.amazonaws.com}

echo "[INFO] - Initializing Conda..."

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

# 2. Activate the 'fargate' environment
echo "[INFO] - Activating conda environment: $ENV_NAME"
conda activate $ENV_NAME

if [ $? -ne 0 ]; then
    echo "[ERROR] - Failed to activate environment '$ENV_NAME'. Does it exist?"
    echo "Tip: Create it with 'conda create -n $ENV_NAME python=3.9'"
    exit 1
fi


echo "[INFO] - Checking if Locust is already installed..."

# Check if the locust command exists in the system PATH
if command -v $LOCUST_CMD &> /dev/null; then
    VERSION=$($LOCUST_CMD -V)
    echo "[INFO] - Locust is already installed: $VERSION"
    
    if [ -f "$LOCUST_FILE" ]; then
        echo "[INFO] - Starting Locust test against $TARGET_HOST..."
        echo "[INFO] - Open http://localhost:8089 in your browser to manage the test."
        locust -f "$LOCUST_FILE" --host "$TARGET_HOST"
    else
        echo "[ERROR] - $LOCUST_FILE not found in the current directory."
        exit 1
    fi

else
    echo "[INFO] - Locust not found. Starting installation..."
    
    # Check if pip is available before trying to install
    if ! command -v pip &> /dev/null && ! command -v pip3 &> /dev/null; then
        echo "[INFO] - Error: 'pip' not found. Please install Python and pip first."
        exit 1
    fi

    # Attempt to install
    pip install locust

    # Verify installation success
    if [ $? -eq 0 ]; then
        VERSION=$($LOCUST_CMD -V)
        echo "[INFO] - Successfully installed: $VERSION"
    else
        echo "[ERROR] - Installation failed. You might need to use 'sudo' or check your permissions."
        exit 1
    fi
fi