#!/usr/bin/env bash
# Exit on an error or unset variable so unexpected failures stop the exercise.
set -euo pipefail
# Use the specified user name, or the illustrative lab default.
: "${LAB_USER_NAME:=cloud-engineering-lab-reader}"
# Without explicit --create, print the intended action without calling AWS.
if [[ "${1:-}" != "--create" ]]; then echo "Dry run. To create IAM user '${LAB_USER_NAME}', explicitly run: $0 --create"; exit 0; fi
# Require AWS CLI before performing any AWS action.
command -v aws >/dev/null
# Show the actual caller and account before any creation.
aws sts get-caller-identity --query '{Account:Account,Arn:Arn}' --output table
# Require interactive confirmation; this is a global IAM operation.
read -r -p "Type CREATE to confirm IAM user creation (no policies or keys attached): " agree
[[ "$agree" == CREATE ]] || { echo 'Cancelled'; exit 1; }
# Create the single named user without attaching keys or permissions.
aws iam create-user --user-name "$LAB_USER_NAME" --query 'User.{UserName:UserName,Arn:Arn}' --output table
