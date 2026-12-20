#!/usr/bin/env bash
set -euo pipefail
# Require AWS CLI for these read-only checks.
command -v aws >/dev/null || { echo 'AWS CLI is required' >&2; exit 2; }
# Select the reader’s Region or the London lab default.
: "${AWS_REGION:=eu-west-2}"
# Report the actual CLI version.
printf 'AWS CLI: '; aws --version
# Show the selected Region explicitly.
printf 'Requested Region: %s\n' "$AWS_REGION"
# Retrieve the caller identity; the reader must verify the account is intended.
aws sts get-caller-identity --query '{Account:Account,Arn:Arn,UserId:UserId}' --output table
# Check whether the requested Region is returned by the EC2 API.
aws ec2 describe-regions --region "$AWS_REGION" --region-names "$AWS_REGION" --query 'Regions[].RegionName' --output table
# Report the checks completed; not a deployment or permission audit.
printf 'PASS read-only account and Region preflight. Verify the returned identity before proceeding.\n'
