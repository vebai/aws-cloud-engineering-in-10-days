#!/usr/bin/env bash
set -euo pipefail
# Choose the example Region unless the caller set another.
: "${AWS_REGION:=eu-west-2}"
# Use the supplied network CIDR or the default private range.
: "${VPC_CIDR:=10.20.0.0/16}"
# Display the caller and account before the operation.
aws sts get-caller-identity --query '{Account:Account,Arn:Arn}' --output table
# Show the intended network CIDR and Region for review.
printf 'Proposed VPC: %s in %s\n' "$VPC_CIDR" "$AWS_REGION"
# Preview only unless an explicit creation flag is supplied.
[[ "${1:-}" == --create ]] || { echo 'Dry run. Explicit --create required.'; exit 0; }
# Require interactive confirmation before creating the VPC.
read -r -p 'Type CREATE to create the tagged VPC: ' confirm
[[ "$confirm" == CREATE ]] || exit 1
# Create and tag exactly one VPC, then report its ID and CIDR.
aws ec2 create-vpc --region "$AWS_REGION" --cidr-block "$VPC_CIDR" --tag-specifications 'ResourceType=vpc,Tags=[{Key=Name,Value=shop-dev-vpc},{Key=Project,Value=aws-cloud-engineering-in-10-days}]' --query 'Vpc.{VpcId:VpcId,CidrBlock:CidrBlock}' --output table
