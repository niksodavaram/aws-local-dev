# In aws-local-dev/localstack/run-commands.sh
#!/bin/bash

# Get the absolute path to the project root
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Activate virtualenv
source "$PROJECT_ROOT/localstackvenv/bin/activate"

# Function to run IAM setup
run_iam_setup() {
    echo "Running IAM setup..."
    bash "$PROJECT_ROOT/awsacountsetup/setup-iam.sh"
    bash "$PROJECT_ROOT/awsacountsetup/create-service-account.sh"
}

# Function to run Keycloak setup
run_keycloak_setup() {
    echo "Running Keycloak setup..."
    bash "$PROJECT_ROOT/oauth/setup-keycloak.sh"
}

# Function to run tests
run_tests() {
    echo "Running tests..."
    bash "$PROJECT_ROOT/test-script.sh"
}

# Main command handler
case "$1" in
    "iam")
        run_iam_setup
        ;;
    "keycloak")
        run_keycloak_setup
        ;;
    "test")
        run_tests
        ;;
    "aws")
        shift
        awslocal "$@"
        ;;
    *)
        echo "Usage: $0 {iam|keycloak|test|aws}"
        exit 1
        ;;
esac