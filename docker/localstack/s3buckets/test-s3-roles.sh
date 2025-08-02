#!/bin/bash
# save as test-keycloak-s3.sh

# Get token for each role
echo "Getting tokens from Keycloak..."

# Get admin token
ADMIN_TOKEN=$(curl -s -X POST http://localhost:8080/realms/aws-local/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=aws-local" \
  -d "client_secret=$CLIENT_SECRET" \
  -d "grant_type=client_credentials" \
  -d "role=aws-admin" | jq -r '.access_token')

# Get developer token
DEV_TOKEN=$(curl -s -X POST http://localhost:8080/realms/aws-local/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=aws-local" \
  -d "client_secret=$CLIENT_SECRET" \
  -d "grant_type=client_credentials" \
  -d "role=aws-developer" | jq -r '.access_token')

# Get QA token
QA_TOKEN=$(curl -s -X POST http://localhost:8080/realms/aws-local/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=aws-local" \
  -d "client_secret=$CLIENT_SECRET" \
  -d "grant_type=client_credentials" \
  -d "role=aws-qa" | jq -r '.access_token')

echo "Testing S3 access with tokens..."

# Test SuperAdmin access
echo "Testing SuperAdmin access:"
curl -H "Authorization: Bearer $ADMIN_TOKEN" \
  http://localhost:4566/_aws/s3/superadmin-bucket

# Test Developer access
echo "Testing Developer access:"
curl -H "Authorization: Bearer $DEV_TOKEN" \
  http://localhost:4566/_aws/s3/developer-bucket

# Test QA access
echo "Testing QA access:"
curl -H "Authorization: Bearer $QA_TOKEN" \
  http://localhost:4566/_aws/s3/qa-bucket