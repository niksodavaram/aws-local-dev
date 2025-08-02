#!/bin/bash

# Save as setup-iam.sh

# Get the absolute path to the project root
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Ensure virtualenv is activated
source "$PROJECT_ROOT/localstackvenv/bin/activate"

echo "Creating Admin Role and Policy..."
# Create Admin Role
awslocal iam create-role \
    --role-name SuperAdminRole \
    --assume-role-policy-document '{
        "Version": "2012-10-17",
        "Statement": [
            {
                "Effect": "Allow",
                "Principal": {
                    "AWS": "*"
                },
                "Action": "sts:AssumeRole"
            }
        ]
    }'

# Create Admin Policy and capture ARN
ADMIN_POLICY_ARN=$(awslocal iam create-policy \
    --policy-name SuperAdminPolicy \
    --policy-document '{
        "Version": "2012-10-17",
        "Statement": [
            {
                "Effect": "Allow",
                "Action": "*",
                "Resource": "*"
            }
        ]
    }' | jq -r '.Policy.Arn')

echo "Admin Policy ARN: $ADMIN_POLICY_ARN"

echo "Creating Users..."
# Create Users
for user in "superadmin" "dev1" "dev2" "qa1" "qa2"
do 
    # Create user
    awslocal iam create-user --user-name $user

    # Create Access Key
    awslocal iam create-access-key --user-name $user

    # Create Password
    awslocal iam create-login-profile \
        --user-name $user \
        --password "Initial123!" \
        --password-reset-required
done

echo "Attaching Admin Policy to superadmin..."
# Attach admin policy to superadmin using captured ARN
awslocal iam attach-user-policy \
    --user-name superadmin \
    --policy-arn "$ADMIN_POLICY_ARN"

echo "Creating Developer Group and Policy..."
# Create Developer Group
awslocal iam create-group --group-name Developers

# Create Developer Policy and capture ARN
DEV_POLICY_ARN=$(awslocal iam create-policy \
    --policy-name DeveloperPolicy \
    --policy-document '{
        "Version": "2012-10-17", 
        "Statement": [
            {
                "Effect": "Allow",
                "Action": [
                    "s3:*",
                    "dynamodb:*",
                    "lambda:*"
                ],
                "Resource": "*"
            }
        ]
    }' | jq -r '.Policy.Arn')

echo "Developer Policy ARN: $DEV_POLICY_ARN"

echo "Adding developers to group..."
# Add developers to group
awslocal iam add-user-to-group --group-name Developers --user-name dev1
awslocal iam add-user-to-group --group-name Developers --user-name dev2

echo "Creating QA Group and Policy..."
# Create QA group
awslocal iam create-group --group-name QA

# Create QA Policy and capture ARN
QA_POLICY_ARN=$(awslocal iam create-policy \
    --policy-name QAPolicy \
    --policy-document '{
        "Version": "2012-10-17",
        "Statement": [
            {
                "Effect": "Allow",
                "Action": [
                    "s3:Get*",
                    "s3:List*",
                    "lambda:Invoke*"
                ],
                "Resource": "*"
            }
        ]
    }' | jq -r '.Policy.Arn')

echo "QA Policy ARN: $QA_POLICY_ARN"

echo "Adding QA users to group..."
# Add QAs to group
awslocal iam add-user-to-group --group-name QA --user-name qa1
awslocal iam add-user-to-group --group-name QA --user-name qa2

echo "Attaching policies to groups..."
# Attach policies to groups using captured ARNs
awslocal iam attach-group-policy \
    --group-name Developers \
    --policy-arn "$DEV_POLICY_ARN"

awslocal iam attach-group-policy \
    --group-name QA \
    --policy-arn "$QA_POLICY_ARN"

echo "Verifying setup..."
# Verify the setup
echo "Listing Users:"
awslocal iam list-users

echo "Listing Groups:"
awslocal iam list-groups

echo "Listing Policies:"
awslocal iam list-policies --scope Local

echo "Listing Group Memberships:"
echo "Developers group:"
awslocal iam get-group --group-name Developers
echo "QA group:"
awslocal iam get-group --group-name QA

echo "Listing Policy Attachments:"
echo "SuperAdmin Policy:"
awslocal iam list-entities-for-policy --policy-arn "$ADMIN_POLICY_ARN"
echo "Developer Policy:"
awslocal iam list-entities-for-policy --policy-arn "$DEV_POLICY_ARN"
echo "QA Policy:"
awslocal iam list-entities-for-policy --policy-arn "$QA_POLICY_ARN"

echo "IAM setup complete!"