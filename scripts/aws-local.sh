#!/bin/bash

# Set explicit paths for LocalStack environment
VENV_PATH="/home/nik/aws-local-dev/docker/localstack/localstackvenv"

# Activate virtualenv
if [ -f "$VENV_PATH/bin/activate" ]; then
    source "$VENV_PATH/bin/activate"
fi

# Set AWS configs
export AWS_CONFIG_FILE="$VENV_PATH/.aws/config"
export AWS_SHARED_CREDENTIALS_FILE="$VENV_PATH/.aws/credentials"
export AWS_DEFAULT_REGION=us-east-1
export AWS_PROFILE=default

# Run command
awslocal "$@"