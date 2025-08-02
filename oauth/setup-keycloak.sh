#!/bin/bash
# save as setup-keycloak.sh

# Get the absolute path to the project root
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Ensure virtualenv is activated
source "$PROJECT_ROOT/localstackvenv/bin/activate"

echo "Getting Keycloak access token..."
# Get Access Token
export ACCESS_TOKEN=$(curl -X POST http://localhost:8080/realms/master/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=admin" \
  -d "password=admin" \
  -d "grant_type=password" \
  -d "client_id=admin-cli" | jq -r '.access_token')

echo "Creating AWS Local realm..."
# Create new realm (ignore if exists)
curl -X POST http://localhost:8080/admin/realms \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "realm": "aws-local",
    "enabled": true,
    "displayName": "AWS Local Development"
  }' || true

echo "Creating AWS client for IAM integration..."
# Create client for AWS
CLIENT_RESPONSE=$(curl -X POST http://localhost:8080/admin/realms/aws-local/clients \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "clientId": "aws-local",
    "enabled": true,
    "protocol": "openid-connect",
    "publicClient": false,
    "directAccessGrantsEnabled": true,
    "serviceAccountsEnabled": true,
    "authorizationServicesEnabled": true,
    "redirectUris": ["http://localhost:4566/*"],
    "webOrigins": ["http://localhost:4566"]
  }')

# Get all clients to find the client ID
ALL_CLIENTS=$(curl -X GET http://localhost:8080/admin/realms/aws-local/clients \
  -H "Authorization: Bearer $ACCESS_TOKEN")

CLIENT_ID=$(echo "$ALL_CLIENTS" | jq -r '.[] | select(.clientId=="aws-local") | .id')

if [ -z "$CLIENT_ID" ]; then
    echo "Failed to create client"
    exit 1
fi

echo "Getting client secret..."
# Get client secret
CLIENT_SECRET=$(curl -X GET "http://localhost:8080/admin/realms/aws-local/clients/$CLIENT_ID/client-secret" \
  -H "Authorization: Bearer $ACCESS_TOKEN" | jq -r '.value')

echo "Creating AWS roles..."
# Create roles matching IAM groups (ignore if exists)
curl -X POST http://localhost:8080/admin/realms/aws-local/roles \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "aws-admin",
    "description": "AWS Administrator role"
  }' || true

curl -X POST http://localhost:8080/admin/realms/aws-local/roles \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "aws-developer",
    "description": "AWS Developer role"
  }' || true

curl -X POST http://localhost:8080/admin/realms/aws-local/roles \
  -H "Authorization: Bearer $ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "aws-qa",
    "description": "AWS QA role"
  }' || true

echo "Creating credential process script..."
# Create the credential process script in virtualenv bin directory
cat > "$PROJECT_ROOT/localstackvenv/bin/aws-credential-process" << 'EOF'
#!/bin/bash

# Get token from Keycloak
TOKEN_RESPONSE=$(curl -s -X POST "$3" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=client_credentials" \
  -d "client_id=$1" \
  -d "client_secret=$2")

ACCESS_TOKEN=$(echo $TOKEN_RESPONSE | jq -r '.access_token')

# Output AWS credential format
cat << END
{
  "Version": 1,
  "AccessKeyId": "LKIAQAAAAAAABCY5AA6D",
  "SecretAccessKey": "A9eizWDxKLzLGWAYzetzrjoWUOOKtCkleRmHXjDy",
  "SessionToken": "$ACCESS_TOKEN",
  "Expiration": "$(date -u -d '+1 hour' +'%Y-%m-%dT%H:%M:%SZ')"
}
END
EOF

# Make the script executable
chmod +x "$PROJECT_ROOT/localstackvenv/bin/aws-credential-process"

# Create AWS config directory in virtualenv
mkdir -p "$PROJECT_ROOT/localstackvenv/.aws"

echo "Creating AWS credentials file..."
cat > "$PROJECT_ROOT/localstackvenv/.aws/credentials" << EOF
[default]
aws_access_key_id = LKIAQAAAAAAABCY5AA6D
aws_secret_access_key = A9eizWDxKLzLGWAYzetzrjoWUOOKtCkleRmHXjDy

[aws-local]
credential_process = $PROJECT_ROOT/localstackvenv/bin/aws-credential-process aws-local ${CLIENT_SECRET} http://localhost:8080/realms/aws-local/protocol/openid-connect/token
EOF

cat > "$PROJECT_ROOT/localstackvenv/.aws/config" << EOF
[default]
region = us-east-1
output = json

[profile aws-local]
region = us-east-1
output = json
EOF

# Add AWS configuration to virtualenv activate script
echo "Adding AWS configuration to virtualenv..."
cat >> "$PROJECT_ROOT/localstackvenv/bin/activate" << EOF

# AWS Configuration
export AWS_CONFIG_FILE="$PROJECT_ROOT/localstackvenv/.aws/config"
export AWS_SHARED_CREDENTIALS_FILE="$PROJECT_ROOT/localstackvenv/.aws/credentials"
export AWS_PROFILE=aws-local
export AWS_DEFAULT_REGION=us-east-1
EOF

# Source the updated activate script
source "$PROJECT_ROOT/localstackvenv/bin/activate"

echo "Testing configuration..."
# Test AWS CLI with new credentials
awslocal sts get-caller-identity

echo "Setup complete!"
echo "Client ID: aws-local"
echo "Client Secret: $CLIENT_SECRET"
echo ""
echo "The OAuth configuration is now set up in your virtualenv."
echo "To use AWS CLI with OAuth:"
echo "1. Make sure your virtualenv is activated:"
echo "   source $PROJECT_ROOT/localstackvenv/bin/activate"
echo ""
echo "2. Use awslocal commands:"
echo "   awslocal s3 ls"
echo "   awslocal iam list-users"
echo "   awslocal sts get-caller-identity"