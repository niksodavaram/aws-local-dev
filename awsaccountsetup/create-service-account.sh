#!/bin/bash
# save as create-service-account.sh

echo "Creating test automation service account..."

# Create service account user
awslocal iam create-user --user-name testautomation-service-account || true

# Delete existing access keys if any
existing_keys=$(awslocal iam list-access-keys --user-name testautomation-service-account --query 'AccessKeyMetadata[*].AccessKeyId' --output text)
for key in $existing_keys; do
    awslocal iam delete-access-key --user-name testautomation-service-account --access-key-id "$key"
done

# Create new access key
ACCESS_KEY=$(awslocal iam create-access-key --user-name testautomation-service-account)
ACCESS_KEY_ID=$(echo "$ACCESS_KEY" | jq -r '.AccessKey.AccessKeyId')
SECRET_ACCESS_KEY=$(echo "$ACCESS_KEY" | jq -r '.AccessKey.SecretAccessKey')

# Create service account policy
awslocal iam create-policy \
    --policy-name TestautomationServicePolicy \
    --policy-document '{
        "Version": "2012-10-17",
        "Statement": [
            {
                "Effect": "Allow",
                "Action": [
                    "s3:GetObject",
                    "s3:PutObject",
                    "s3:ListBucket"
                ],
                "Resource": "*"
            }
        ]
    }'

# Attach policy to service account
POLICY_ARN=$(awslocal iam list-policies --scope Local --query "Policies[?PolicyName=='TestServicePolicy'].Arn" --output text)
awslocal iam attach-user-policy \
    --user-name testautomation-service-account \
    --policy-arn "$POLICY_ARN"

echo "Service account created successfully!"
echo "Access Key ID: $ACCESS_KEY_ID"
echo "Secret Access Key: $SECRET_ACCESS_KEY"