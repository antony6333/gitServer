#!/bin/bash

# Script to create a shared Git repository
# Usage: ./init-shared-repo.sh <repository-name>

if [ -z "$1" ]; then
    echo "Usage: $0 <repository-name>"
    echo "Example: $0 myproject.git"
    exit 1
fi

REPO_NAME=$1

# Ensure repository name ends with .git
if [[ ! $REPO_NAME == *.git ]]; then
    REPO_NAME="${REPO_NAME}.git"
fi

echo "Creating shared repository: $REPO_NAME"

# Create repository directory
cd /git
if [ -d "$REPO_NAME" ]; then
    echo "Error: Repository $REPO_NAME already exists!"
    exit 1
fi

# Initialize bare repository with group sharing
mkdir "$REPO_NAME"
cd "$REPO_NAME"
git init --bare --shared=group

# Set ownership to git:git (all users in git group can access)
cd /git
chown -R git:git "$REPO_NAME"
chmod -R 775 "$REPO_NAME"
chmod -R g+rwxs "$REPO_NAME"

# Configure git to allow pushes from all group members
cd "/git/$REPO_NAME"
git config core.sharedRepository group
git config receive.denyNonFastforwards false

echo "Repository $REPO_NAME created successfully!"
echo "All users in the 'git' group can access this repository."
echo ""
echo "Clone with: git clone ssh://username@host:2222/git/$REPO_NAME"
