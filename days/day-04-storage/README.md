# Day 4 — Inspect S3 storage

**Objective:** Understand S3 object storage and verify private bucket access, encryption and public-access controls.

**Where to run:** Mac/Linux or CloudShell, from repository root. **File:** [`run-chapter.sh`](run-chapter.sh) (read-only; requires an existing bucket).

1. Choose a bucket **you own**, in the correct Region, and set:
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Set the globally unique name of your own lab bucket.
   export BUCKET_NAME=REPLACE_WITH_YOUR_BUCKET_NAME
   # Show the actual AWS account and caller; stop if they are not your lab identity.
   aws sts get-caller-identity
   ```
2. If your book exercise calls for a new bucket, create it deliberately using AWS Console or the following **billable** example (names are globally unique and must be replaced):
   ```bash
   # Create the verified dedicated bucket in the intended Region.
   aws s3api create-bucket --bucket "$BUCKET_NAME" --region "$AWS_REGION" --create-bucket-configuration LocationConstraint="$AWS_REGION"
   # Enable all four bucket-level public-access protections.
   aws s3api put-public-access-block --bucket "$BUCKET_NAME" --region "$AWS_REGION" --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
   # Set the dedicated bucket default encryption to SSE-S3 (AES256).
   aws s3api put-bucket-encryption --bucket "$BUCKET_NAME" --region "$AWS_REGION" --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
   ```
   Explicit `LocationConstraint` syntax here targets `eu-west-2`; special cases such as `us-east-1` use different creation syntax.
3. Read-only verification:
   ```bash
   # Read the actual bucket access and security configuration.
   bash days/day-04-storage/run-chapter.sh
   # List buckets or the selected bucket contents, without modifying them.
   aws s3 ls "s3://$BUCKET_NAME/" --region "$AWS_REGION"
   ```
4. **Verify:** `head-bucket` returns successfully (normally no output), the four Block Public Access flags are `true`, and the encryption response includes the expected algorithm (`AES256` for the example). The object listing may be empty for a new bucket. The helper prints a warning rather than failing on some inspection errors: read the actual results, not just the script exit code. `AccessDenied` may reflect IAM rather than nonexistence.

**Cleanup:** If this is a dedicated disposable lab bucket, review its contents, versions and delete markers; use `aws s3 rb "s3://$BUCKET_NAME" --force` only for an **unversioned** disposable bucket after confirmation. Versioned buckets require additional removal of versions/delete markers, and Object Lock/MFA Delete can block deletion. Do not delete any bucket that has unrelated data. See [cleanup](../../docs/cleanup.md). Next: [Day 5](../day-05-vpc/README.md).
