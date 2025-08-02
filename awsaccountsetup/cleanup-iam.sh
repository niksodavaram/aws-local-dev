#!/bin/bash

# In aws-local-dev/localstack/iampolicies/setup-iam.sh
#!/bin/bash

# Get the absolute path to the project root
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Ensure virtualenv is activated
source "$PROJECT_ROOT/localstackvenv/bin/activate"

echo "Cleaning up existing IAM resources..."

# Function to delete user and their resources
delete_user() {
    local username=$1
    echo "Deleting user: $username"
    
    # Remove user from groups
    for group in $(awslocal iam list-groups-for-user --user-name $username --query 'Groups[].GroupName' --output text 2>/dev/null); do
        awslocal iam remove-user-from-group --user-name $username --group-name $group
    done
    
    # Delete login profile
    awslocal iam delete-login-profile --user-name $username 2>/dev/null
    
    # Delete access keys
    for key in $(awslocal iam list-access-keys --user-name $username --query 'AccessKeyMetadata[].AccessKeyId' --output text 2>/dev/null); do
        awslocal iam delete-access-key --user-name $username --access-key-id $key
    done
    
    # Detach user policies
    for policy in $(awslocal iam list-attached-user-policies --user-name $username --query 'AttachedPolicies[].PolicyArn' --output text 2>/dev/null); do
        awslocal iam detach-user-policy --user-name $username --policy-arn $policy
    done
    
    # Delete user
    awslocal iam delete-user --user-name $username
}

# Function to delete group and its resources
delete_group() {
    local groupname=$1
    echo "Deleting group: $groupname"
    
    # Remove users from group
    for user in $(awslocal iam get-group --group-name $groupname --query 'Users[].UserName' --output text 2>/dev/null); do
        awslocal iam remove-user-from-group --group-name $groupname --user-name $user
    done
    
    # Detach group policies
    for policy in $(awslocal iam list-attached-group-policies --group-name $groupname --query 'AttachedPolicies[].PolicyArn' --output text 2>/dev/null); do
        awslocal iam detach-group-policy --group-name $groupname --policy-arn $policy
    done
    
    # Delete group
    awslocal iam delete-group --group-name $groupname
}

# Delete users
for user in superadmin superadmin1 dev1 dev2 qa1 qa2; do
    delete_user $user 2>/dev/null
done

# Delete groups
for group in Developers QA; do
    delete_group $group 2>/dev/null
done

# Delete policies
for policy in $(awslocal iam list-policies --scope Local --query 'Policies[].Arn' --output text); do
    echo "Deleting policy: $policy"
    awslocal iam delete-policy --policy-arn $policy
done

# Delete roles
for role in $(awslocal iam list-roles --query 'Roles[].RoleName' --output text); do
    if [[ $role != "aws"* ]]; then  # Don't delete AWS service roles
        echo "Deleting role: $role"
        # Detach role policies
        for policy in $(awslocal iam list-attached-role-policies --role-name $role --query 'AttachedPolicies[].PolicyArn' --output text 2>/dev/null); do
            awslocal iam detach-role-policy --role-name $role --policy-arn $policy
        done
        awslocal iam delete-role --role-name $role
    fi
done

echo "Cleanup complete!"