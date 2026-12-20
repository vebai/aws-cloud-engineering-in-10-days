# Day 9 — CloudFormation: declare, update, review and clean up

**Objective:** Use one S3 bucket with versioning initially enabled to learn the CloudFormation lifecycle: describe → deploy → verify → change → review → detect drift → remove. Follow Chapter 9 of the book; use the three matching files below.

**Where to run:** Use the AWS Management Console for the guided stack workflow. Use your Mac terminal or CloudShell for AWS CLI verification. Check the Region and AWS account before any creation or deletion.

## Book-aligned S3 workshop

1. Read [01-baseline.yml](templates/01-baseline.yml). In **CloudFormation → Stacks → Create stack**, upload it and name the stack `shop-dev-storage`. This creates a versioned S3 bucket with an AWS-generated physical name.
2. Confirm `CREATE_COMPLETE` and inspect the bucket's versioning status. Keep a private record of the physical bucket name. Do not upload important data.
3. Read [02-parameterised.yml](templates/02-parameterised.yml). Choose **Update stack** on the *same* stack, upload this template, and accept the `EnvironmentName=dev` default. Verify the Environment tag and `BucketName` output.
4. Read [03-suspend-versioning.yml](templates/03-suspend-versioning.yml). Choose **Create change set for current stack**, upload it, name the change set `suspend-versioning`, and inspect the proposed modification before choosing whether to execute. A change set is a proposal, not a guarantee of successful deployment.
5. Follow the book's **Drift** exercise. Check the stack's drift result and any resource differences; capture evidence privately. The check is asynchronous: wait for detection to complete, then compare the actual resource properties with the template rather than assuming `IN_SYNC`.
6. **Cleanup:** Delete objects, object versions and delete markers from the dedicated stack bucket before deleting its stack; delete the stack and verify the deletion. Do not delete your Day 4 bucket or another user's S3 objects. Follow [the full cleanup guide](../../docs/cleanup.md).

### Verify the S3 stack from your local terminal

After creating the stack in the Console, set its actual name. Use the same commands after the update and again after executing the versioning change set, if you choose to execute it. Do not execute a change set just to make an expected result match.

```bash
# Set the intended AWS Region explicitly.
export AWS_REGION=eu-west-2
# Confirm the account matches the Console deployment.
aws sts get-caller-identity
# Select the stack created for this Day 9 exercise.
export STACK_NAME=shop-dev-storage
# Inspect its current state and outputs.
aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$AWS_REGION" --query 'Stacks[].{Status:StackStatus,Outputs:Outputs}' --output json
# Read the physical name of the S3 bucket owned by this stack.
BUCKET_NAME="$(aws cloudformation describe-stack-resource --stack-name "$STACK_NAME" --logical-resource-id ShopBucket --region "$AWS_REGION" --query 'StackResourceDetail.PhysicalResourceId' --output text)"
# Check the bucket's actual versioning status.
aws s3api get-bucket-versioning --bucket "$BUCKET_NAME" --region "$AWS_REGION"
```

After the parameterised update only:

```bash
# Read the actual environment tag set by that update.
aws s3api get-bucket-tagging --bucket "$BUCKET_NAME" --region "$AWS_REGION"
```

| Stage | Expected evidence |
|---|---|
| Baseline | `CREATE_COMPLETE`; S3 versioning `Enabled`. No environment tag is defined yet; a missing-tag response at this stage is expected. |
| Parameterised update | `UPDATE_COMPLETE`; same physical bucket, `Environment=dev` (or the selected value), `BucketName` output, versioning still enabled. |
| Change-set review | Proposal describes modification of the existing bucket's versioning. Do not proceed if it would unexpectedly replace the bucket. Before execution, versioning remains enabled. |
| After optional execution | `UPDATE_COMPLETE`; same bucket, versioning `Suspended`. Previously stored versions remain; suspension does not empty the bucket. |
| Drift detection | Detection completes and reports the actual drift state for supported properties. A change made outside CloudFormation may produce `DRIFTED`. |

While the change set is still pending execution, use the actual change-set name chosen in the Console:

```bash
# Inspect the proposed changes; this command does not execute them.
aws cloudformation describe-change-set --stack-name "$STACK_NAME" --change-set-name suspend-versioning --region "$AWS_REGION" --query 'Changes[].ResourceChange.{Action:Action,LogicalResource:LogicalResourceId,Replacement:Replacement}' --output table
```

After drift detection completes in the Console, inspect any reported resource differences:

```bash
# Read the latest completed detection's resource drift results.
aws cloudformation describe-stack-resource-drifts --stack-name "$STACK_NAME" --region "$AWS_REGION" --query 'StackResourceDrifts[].{Resource:LogicalResourceId,Status:StackResourceDriftStatus,Diff:PropertyDifferences}' --output json
```

After confirming ownership and emptying the stack-owned bucket including **all versions and delete markers**, use the Console deletion workflow or the following local CLI alternative, not both at once:

```bash
# Request deletion of the confirmed Day 9 storage stack only.
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$AWS_REGION"
# Wait for CloudFormation to confirm the stack deletion completed.
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$AWS_REGION"
```

**Success:** the stack deletion completes and the physical S3 bucket is removed. Review stack events if deletion fails; do not manually delete unrelated resources.

**Local checks (Mac or CloudShell, from repository root):**
```bash
# Select the Region for the AWS lab operations.
export AWS_REGION=eu-west-2
# Show the actual AWS account and caller; stop if they are not your lab identity.
aws sts get-caller-identity
# Run offline source checks without calling AWS.
./validation/validate-repo.sh
# If installed:
cfn-lint days/day-09-infrastructure-as-code/templates/*.yml
```
CloudFormation service-side validation (read-only) can also check each of these templates:
```bash
# Check each of the three book-aligned S3 templates.
for template in days/day-09-infrastructure-as-code/templates/*.yml; do
  # Run a service-side template check without deploying resources.
  aws cloudformation validate-template --template-body "file://$template" --region "$AWS_REGION"
done
```
Passing syntax or service validation does not prove deployment.

## Optional VPC and security-group examples

These are *additional*, independent reference assets, not the Chapter 9 S3 workshop: [shop-network.yaml](shop-network.yaml) and [shop-security-group.yaml](shop-security-group.yaml). They were used for a separate controlled network validation; they do not deploy the full ALB/Auto Scaling architecture.

The network template creates a VPC, two public subnets, an internet gateway and routes. Automatic public IPv4 assignment is disabled on the subnets. It does not create private subnets, EC2, NAT, ALB or ASG. The security-group template requires existing compatible VPC and ALB security-group IDs and has not been live-deployed as part of this validation.

To use the optional network example, review ownership, Region and costs, then:
```bash
# Create or update the separate network stack; review ownership and cost first.
aws cloudformation deploy --template-file days/day-09-infrastructure-as-code/shop-network.yaml --stack-name shop-lab-network --region "$AWS_REGION"
# Display the selected stack status and outputs.
aws cloudformation describe-stacks --stack-name shop-lab-network --region "$AWS_REGION"
```
**Expected:** `CREATE_COMPLETE` and outputs for the VPC and the two public subnets. When finished and after checking there are no dependent resources:
```bash
# Request deletion of the confirmed lab-owned stack.
aws cloudformation delete-stack --stack-name shop-lab-network --region "$AWS_REGION"
# Wait for CloudFormation to finish deleting the stack.
aws cloudformation wait stack-delete-complete --stack-name shop-lab-network --region "$AWS_REGION"
```

**Next:** [Day 10 — Operations](../day-10-operations/README.md).
