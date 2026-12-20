#!/usr/bin/env bash
set -euo pipefail
# Select the lab Region if one was not set.
: "${AWS_REGION:=eu-west-2}"
# Require the actual name of a reader-owned bucket.
: "${BUCKET_NAME:?Set BUCKET_NAME to a bucket you own}"
# Display the actual caller ARN before the read-only inspection.
aws sts get-caller-identity --query 'Arn' --output text
# Print the bucket being checked and requested Region.
printf 'Inspecting bucket %s in %s\n' "$BUCKET_NAME" "$AWS_REGION"
# Check whether the bucket is accessible; successful output is usually empty.
aws s3api head-bucket --bucket "$BUCKET_NAME" --region "$AWS_REGION"
# Inspect four public-access controls; investigate if the API cannot return them.
aws s3api get-public-access-block --bucket "$BUCKET_NAME" --region "$AWS_REGION" || echo 'Public Access Block not returned; investigate.'
# Read the encryption settings; a warning is not verification.
aws s3api get-bucket-encryption --bucket "$BUCKET_NAME" --region "$AWS_REGION" || echo 'Bucket encryption status could not be verified.'
