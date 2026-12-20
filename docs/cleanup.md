# Complete AWS lab cleanup — explicit, dependency-aware procedure

**Goal:** Remove **only** AWS resources you created for this 10-day lab, and verify no billable lab dependencies remain. No script in this repository automatically deletes resources. These instructions are intentionally manual because accounts and names differ and unintended deletion is irreversible.

## A. Establish the deletion boundary FIRST (local Mac/Linux or CloudShell)

1. Confirm the exact account and selected Region:
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Show the actual AWS account and caller; stop if they are not your lab identity.
   aws sts get-caller-identity
   # Inspect the active credential and Region sources (masked values).
   aws configure list
   # Inspect selected live resources in the Region; this is not a deletion list.
   ./validation/inventory-resources.sh
   ```
2. Open your **private ledger** (do not commit to Git). For each lab-created resource, record `type / name / ID / Region / creation method / depends-on / deletion evidence`. Use EC2/ASG/ELB, VPC, CloudFormation, S3, CloudWatch and IAM consoles to cross-check. If you created resources in other Regions, repeat inventory for each Region. **IAM is global**, while S3 bucket names are global but buckets have a home Region.
3. Identify resources that are **not** lab-created (default VPC, production apps, shared roles, company resources). Never delete them. Preserve logs/evidence you need before deleting them. Stop the lab before cleaning it up.

## B. Remove application infrastructure, starting with owners

**These are templates, not a copy/paste batch. Replace placeholders after checking IDs and ownership.** Some commands require privileges or fail if a dependency still exists.

### 1. CloudFormation-managed resources

If CloudFormation created an ALB/ASG/EC2 or VPC, prefer deleting the owning stack rather than manually deleting stack-managed children. Inspect first:
```bash
# List existing stacks and their states; identify the lab-owned stack.
aws cloudformation list-stacks --region "$AWS_REGION" --stack-status-filter CREATE_COMPLETE UPDATE_COMPLETE DELETE_FAILED --output table
# Inspect the resources owned by the named stack.
aws cloudformation describe-stack-resources --stack-name REPLACE_WITH_LAB_STACK --region "$AWS_REGION"
```

Delete **dependent** application/security-group stacks **before** the underlying VPC/network stack:
```bash
# Request deletion of the confirmed lab-owned stack.
aws cloudformation delete-stack --stack-name REPLACE_WITH_LAB_APP_STACK --region "$AWS_REGION"
# Wait for CloudFormation to finish deleting the stack.
aws cloudformation wait stack-delete-complete --stack-name REPLACE_WITH_LAB_APP_STACK --region "$AWS_REGION"
```

Do not use the sample stack name unless it actually belongs to you. A failed wait needs `describe-stack-events` diagnosis; never assume deletion succeeded.

### 2. Auto Scaling groups (manual lab infrastructure only)

Inspect group and attached instances first:
```bash
# Observe the group, capacity and its current instances.
aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names REPLACE_WITH_LAB_ASG --region "$AWS_REGION"
```

After verifying this is a disposable lab group, remove it **before** separately terminating instances (otherwise it may recreate them):
```bash
# Delete only the disposable lab group and its instances after confirming ownership.
aws autoscaling delete-auto-scaling-group --auto-scaling-group-name REPLACE_WITH_LAB_ASG --force-delete --region "$AWS_REGION"
```

`--force-delete` can terminate group instances and disrupt services: use only for a group that is exclusively yours. Check that the group is absent and instances are terminating; wait for removal and inspect remaining EC2 instances. If a CloudFormation stack owns the group, delete the stack instead.

### 3. ALB and target groups (manual lab infrastructure only)

Inspect exact ARN and group dependencies:
```bash
# List load balancers to confirm the actual lab ARN.
aws elbv2 describe-load-balancers --region "$AWS_REGION" --output table
# Inspect target-group configuration and its health-check settings.
aws elbv2 describe-target-groups --region "$AWS_REGION" --output table
```

Once you know the **lab-only** load balancer ARN:
```bash
# Request deletion of only the confirmed lab ALB.
aws elbv2 delete-load-balancer --load-balancer-arn REPLACE_WITH_LAB_ALB_ARN --region "$AWS_REGION"
# Wait until the named ALB has been removed.
aws elbv2 wait load-balancers-deleted --load-balancer-arns REPLACE_WITH_LAB_ALB_ARN --region "$AWS_REGION"
# Remove the unused lab target group after listener dependencies are gone.
aws elbv2 delete-target-group --target-group-arn REPLACE_WITH_LAB_TARGET_GROUP_ARN --region "$AWS_REGION"
```

A target group can only be deleted after listeners/rules no longer use it and its load balancer is removed. Check for deletion protection first. Do **not** remove an unrelated ALB. A Network Load Balancer uses the same API family.

### 4. EC2 instances, EBS and launch templates

Check instance ownership and ASG membership before termination:
```bash
# List instances, their state and tags for ownership checks.
aws ec2 describe-instances --region "$AWS_REGION" --query 'Reservations[].Instances[].{Id:InstanceId,State:State.Name,Tags:Tags}' --output table
```

For a standalone **lab-only** instance:
```bash
# Terminate only the verified standalone lab instance.
aws ec2 terminate-instances --instance-ids i-REPLACE_WITH_LAB_INSTANCE --region "$AWS_REGION"
# Wait for termination to complete.
aws ec2 wait instance-terminated --instance-ids i-REPLACE_WITH_LAB_INSTANCE --region "$AWS_REGION"
```

Inspect any surviving EBS volumes, snapshots and AMIs you created; some volumes are **not** deleted on termination:
```bash
# Inspect remaining volumes and attachments for retained storage.
aws ec2 describe-volumes --region "$AWS_REGION" --query 'Volumes[].{ID:VolumeId,State:State,Size:Size,Attachments:Attachments}' --output table
# List self-owned snapshots; check whether they were created for this lab.
aws ec2 describe-snapshots --owner-ids self --region "$AWS_REGION" --query 'Snapshots[].{ID:SnapshotId,Volume:VolumeId}' --output table
# Inspect surviving launch template IDs and names.
aws ec2 describe-launch-templates --region "$AWS_REGION" --output table
```

Only after confirming a resource is lab-owned and unused, use `aws ec2 delete-volume --volume-id vol-...`, `aws ec2 delete-snapshot --snapshot-id snap-...`, or `aws ec2 delete-launch-template --launch-template-id lt-...` with the actual ID. Do not delete in-use or shared resources.

## C. Remove observability and storage

### 5. CloudWatch log groups and alarms

Confirm the names first:
```bash
# Check log-group names and retention settings in the chosen Region.
aws logs describe-log-groups --log-group-name-prefix /shop-dev/nginx/ --region "$AWS_REGION" --output table
# Inspect existing CloudWatch alarm names and states.
aws cloudwatch describe-alarms --region "$AWS_REGION" --output table
```

If these **two** groups are exclusively from the lab and evidence is no longer needed:
```bash
# Delete only the confirmed, disposable lab log group after preserving evidence.
aws logs delete-log-group --log-group-name /shop-dev/nginx/access --region "$AWS_REGION"
# Delete only the confirmed, disposable lab log group after preserving evidence.
aws logs delete-log-group --log-group-name /shop-dev/nginx/error --region "$AWS_REGION"
```

For any lab alarm, delete only its exact verified name with `aws cloudwatch delete-alarms --alarm-names REPLACE_WITH_LAB_ALARM --region "$AWS_REGION"`. Inspect metric filters, dashboards and retained metrics if your lab created them; deleting a log group cannot undo already incurred charges.

### 6. S3 buckets and all object versions

List the bucket and determine if it contains important objects or versions:
```bash
# List buckets or the selected bucket contents, without modifying them.
aws s3 ls
# Inspect whether versioning is enabled or suspended.
aws s3api get-bucket-versioning --bucket REPLACE_WITH_LAB_BUCKET
# Inspect retained versions and delete markers before deletion.
aws s3api list-object-versions --bucket REPLACE_WITH_LAB_BUCKET
```

For a **dedicated unversioned, disposable** bucket only (irreversible):
```bash
# Irreversibly remove only the verified unversioned disposable bucket and its objects.
aws s3 rb s3://REPLACE_WITH_LAB_BUCKET --force
```

For versioned buckets, `aws s3 rb --force` alone is insufficient: versions and delete markers need explicit removal, often with additional pagination. Object Lock, retention or MFA Delete may prevent removal. Follow the S3 Console **Empty bucket** workflow after checking bucket identity and delete-marker/version behaviour, and then **Delete bucket**. Never force-remove unrelated or shared data. Check lifecycle configurations, replication destinations and access logs if configured.

## D. Remove networking and IAM after dependants are gone

### 7. NAT gateways, endpoints and Elastic IPs (if created)

NAT gateways can generate charges while provisioned; inspect first:
```bash
# Inspect NAT gateways and their deletion/lifecycle state.
aws ec2 describe-nat-gateways --region "$AWS_REGION" --output table
# Inspect VPC endpoint IDs and states.
aws ec2 describe-vpc-endpoints --region "$AWS_REGION" --output table
# Inspect allocated Elastic IP addresses and their associations.
aws ec2 describe-addresses --region "$AWS_REGION" --output table
```

For **identified lab-only** resources:
```bash
# Request deletion of the confirmed lab NAT gateway.
aws ec2 delete-nat-gateway --nat-gateway-id nat-REPLACE_ME --region "$AWS_REGION"
# Delete only the verified lab-owned VPC endpoint.
aws ec2 delete-vpc-endpoints --vpc-endpoint-ids vpce-REPLACE_ME --region "$AWS_REGION"
```

Wait for NAT gateway deletion before releasing its unassociated Elastic IP with `aws ec2 release-address --allocation-id eipalloc-REPLACE_ME --region "$AWS_REGION"`. Confirm the address is not used elsewhere. Check public IPv4 allocations not associated with an EC2 instance.

### 8. Security groups, subnets, routes, gateways and VPC

If Day 9 CloudFormation created the network, **delete the CloudFormation network stack instead**:
```bash
# Request deletion of the confirmed lab-owned stack.
aws cloudformation delete-stack --stack-name shop-lab-network --region "$AWS_REGION"
# Wait for CloudFormation to finish deleting the stack.
aws cloudformation wait stack-delete-complete --stack-name shop-lab-network --region "$AWS_REGION"
```

If you created a standalone Day 5 VPC using `create-network.sh` and it has **no** dependent nondefault subnets, ENIs, gateways, endpoints, security groups or routes:
```bash
# Delete the confirmed VPC only after its dependencies are removed.
aws ec2 delete-vpc --vpc-id vpc-REPLACE_ME --region "$AWS_REGION"
```

For manually built networks with dependencies, detach/delete dependent interfaces/endpoints/gateways, custom routes/route tables, security groups and subnets **before** deleting the VPC. An internet gateway must be detached from the VPC before deletion. If AWS reports `DependencyViolation`, inspect dependencies rather than blindly retrying. Never delete a shared/default VPC.

### 9. Temporary CloudWatch IAM policy (global scope)

If you added a *temporary inline CloudWatch logging policy* to an existing role, remove **only that policy** after verifying log delivery and saving evidence. Use only your own confirmed role and temporary inline policy names (replace both placeholders using the private ledger):
```bash
# Supply the exact role created or used in your lab, never a historical test identity.
export LAB_ROLE_NAME=REPLACE_WITH_LAB_ROLE_NAME
# Supply the exact temporary inline policy name.
export LAB_POLICY_NAME=REPLACE_WITH_TEMPORARY_POLICY_NAME
# Read the actual temporary inline policy before removal.
aws iam get-role-policy --role-name "$LAB_ROLE_NAME" --policy-name "$LAB_POLICY_NAME"
```

Only after reading the returned policy and confirming it is the temporary grant you added:

```bash
# Remove only the verified temporary inline policy from the role.
aws iam delete-role-policy --role-name "$LAB_ROLE_NAME" --policy-name "$LAB_POLICY_NAME"
```
Re-run `get-role-policy`: `NoSuchEntity` for the confirmed role/policy is evidence that the inline policy is absent. If you attached an AWS-managed policy specifically for this lab, detach only that exact attachment after checking it did not predate the exercise. **Do not delete the existing shared instance role or instance profile.** Use different names if your reader lab has its own dedicated role and policy. Remove local temporary policy JSON files after preserving non-sensitive evidence.

### 10. IAM roles and the optional lab user (global scope)

Check the exact optional IAM user and its dependencies:
```bash
# Inspect the named IAM user and verify ownership.
aws iam get-user --user-name cloud-engineering-lab-reader
```

If you created this user (replace the example name if you used a custom `LAB_USER_NAME`) and it has **no** access keys, console login profile, MFA devices, inline/attached policies or groups, delete it:
```bash
# Remove the verified lab user only after removing its dependencies.
aws iam delete-user --user-name cloud-engineering-lab-reader
```

Otherwise remove owned dependencies carefully first. Instance profiles and roles likewise must be detached from resources before deletion; do not remove shared administrative or SSM roles. IAM changes affect the whole account, not just `eu-west-2`.

## E. Prove cleanup; inspect billing

1. Re-run the [read-only inventory](../validation/inventory-resources.sh) in **every Region used**, and compare it against your **private ledger**. Check S3, IAM, EC2, target groups, EBS, NAT, EIPs, CloudFormation, CloudWatch and any additional lab services.
2. Confirm each stack/ASG/ALB/instance and lab log group is absent. Check AWS Console resource pages for the same account/Region; do not treat an inventory script as comprehensive proof.
3. Use the Billing and Cost Management console (Cost Explorer or Bills) to check charges after cleanup. **Billing data is delayed** and some spend (usage before deletion, snapshots, storage, addresses, data transfer) can continue to appear later.
4. Record any remaining lab resource, why it remains, and a plan to remove it. Stop only when every lab-created resource has an accountable status.

Use [the evidence ledger](evidence.md) to record deletion evidence and intentionally retained resources. For failed deletions, use [troubleshooting](troubleshooting.md) and examine stack events. There is deliberately **no broad `delete-all` script**.
