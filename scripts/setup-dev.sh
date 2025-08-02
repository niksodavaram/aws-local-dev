# In aws-local-dev/localstack/setup-dev.sh
#!/bin/bash

echo "Setting up development environment..."

# Get the absolute path to the project root
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Create/activate virtualenv if it doesn't exist
if [ ! -d "$PROJECT_ROOT/localstackvenv" ]; then
    python3 -m venv "$PROJECT_ROOT/localstackvenv"
fi
source "$PROJECT_ROOT/localstackvenv/bin/activate"

# Install required packages
pip install --upgrade pip
pip install awscli awscli-local

# Start Docker services
docker-compose up -d

# Wait for services to be ready
echo "Waiting for services to start..."
sleep 10

# Run initial setup
./run-commands.sh iam
./run-commands.sh keycloak

echo "Development environment setup complete!"