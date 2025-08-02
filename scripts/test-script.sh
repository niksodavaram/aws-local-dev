#!/bin/bash
# save as test-setup.sh

# Test IAM users
echo "Testing IAM users..."
awslocal iam list-users

# Test groups
echo "Testing IAM groups..."
awslocal iam list-groups

# Test policies
echo "Testing IAM policies..."
awslocal iam list-policies

# Test service account
echo "Testing service account..."
awslocal iam get-user --user-name test-service-account

# Test Keycloak
echo "Testing Keycloak..."
curl http://localhost:8080/health