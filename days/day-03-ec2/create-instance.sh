#!/usr/bin/env bash
# Exit on unexpected command failure or missing variable.
set -euo pipefail
# Choose the lab Region when none is supplied.
: "${AWS_REGION:=eu-west-2}"
# Require existing, reader-owned regional resources and an EC2 instance profile.
required=(AMI_ID SUBNET_ID SECURITY_GROUP_ID INSTANCE_PROFILE_NAME)
# Stop if any required input is missing.
for key in "${required[@]}"; do [[ -n "${!key:-}" ]] || { echo "Set $key first" >&2; exit 2; }; done
# Display the caller so the reader can check the account.
aws sts get-caller-identity --query '{Account:Account,Arn:Arn}' --output table
# Show the exact proposed inputs for inspection.
printf 'Region: %s\nAMI: %s\nSubnet: %s\nSecurity group: %s\nProfile: %s\n' "$AWS_REGION" "$AMI_ID" "$SUBNET_ID" "$SECURITY_GROUP_ID" "$INSTANCE_PROFILE_NAME"
# Default to preview; creation needs an explicit flag.
[[ "${1:-}" == --create ]] || { echo 'Inspection only. Run with --create after verifying values.'; exit 0; }
# Require interactive confirmation before launching a billable instance.
read -r -p 'Type CREATE to launch one billable EC2 instance: ' confirm
[[ "$confirm" == CREATE ]] || exit 1
# Launch one tagged EC2 instance, send the adjacent bootstrap script and return its ID/state.
aws ec2 run-instances --region "$AWS_REGION" --image-id "$AMI_ID" --instance-type "${INSTANCE_TYPE:-t3.micro}" --subnet-id "$SUBNET_ID" --security-group-ids "$SECURITY_GROUP_ID" --iam-instance-profile "Name=$INSTANCE_PROFILE_NAME" --user-data "file://$(cd "$(dirname "$0")" && pwd)/user-data.sh" --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=shop-dev},{Key=Project,Value=aws-cloud-engineering-in-10-days}]' --query 'Instances[].{InstanceId:InstanceId,State:State.Name}' --output table
