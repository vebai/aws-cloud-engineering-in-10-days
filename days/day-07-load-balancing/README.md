# Day 7 — Load balancing and Auto Scaling

**Objective:** Follow a real request through an ALB to a healthy target, and verify that an Auto Scaling group replaces a disposable failed instance.

**Where to run:** Mac/Linux or CloudShell. The ALB/ASG must already exist from the **book's Console lab**; this repository does **not** create them. Do not run the replacement experiment in production.

1. From the EC2/ELB Console, record the lab's actual ALB DNS name, target-group ARN and Auto Scaling group name **privately**. Then, from your local terminal:
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Set the actual ALB DNS hostname, without http://.
   export ALB_DNS_NAME=REPLACE_WITH_ALB_DNS
   # Set the exact ARN of the lab target group.
   export TARGET_GROUP_ARN=REPLACE_WITH_TARGET_GROUP_ARN
   # Set the actual lab Auto Scaling group name.
   export ASG_NAME=REPLACE_WITH_ASG_NAME
   # Show the actual AWS account and caller; stop if they are not your lab identity.
   aws sts get-caller-identity
   # Test the customer request through the ALB.
   curl -v --max-time 15 "http://$ALB_DNS_NAME/"
   # Verify the health endpoint through the ALB rather than localhost.
   curl -i --connect-timeout 5 --max-time 15 "http://$ALB_DNS_NAME/healthz"
   # Inspect target-group configuration and its health-check settings.
   aws elbv2 describe-target-groups --target-group-arns "$TARGET_GROUP_ARN" --region "$AWS_REGION" --query 'TargetGroups[].{Port:Port,Path:HealthCheckPath,Protocol:HealthCheckProtocol}' --output table
   # Inspect registered target IDs, states and reported reason codes.
   aws elbv2 describe-target-health --target-group-arn "$TARGET_GROUP_ARN" --region "$AWS_REGION" --query 'TargetHealthDescriptions[].{Instance:Target.Id,Health:TargetHealth.State,Reason:TargetHealth.Reason}' --output table
   # Observe the group, capacity and its current instances.
   aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG_NAME" --region "$AWS_REGION"
   # Read scaling activity, including replacement and launch failures.
   aws autoscaling describe-scaling-activities --auto-scaling-group-name "$ASG_NAME" --region "$AWS_REGION"
   ```
2. **Expected baseline:** The ALB returns HTTP 200 with the actual Shop catalogue, `/healthz` reports `ok` when tested through the ALB, targets become `healthy`, and the ASG has the intended number of `InService` instances. Check the target group health path (ideally `/healthz`) and confirm the listener forwards to that group in the Console. Health-check transitions can take time; retry read-only checks rather than recreating resources.
3. **Optional controlled recovery:** use the book's termination experiment only with a disposable ASG-managed instance ID. The group may replace it automatically. Before the experiment, record the original instance IDs and expected desired capacity using the read-only queries above. After the book's controlled termination, run the same queries and compare the instance IDs, scaling activity and target health. **Success:** the old instance is gone, a replacement has joined the intended group and passed target health, and the ALB again returns the Shop response. The instance being `running` alone is insufficient. This exercise is not performed by any script in this repository.
4. A request to an EC2 instance's private address from your laptop timing out may be correct. Troubleshoot ALB security group, instance security group source, subnet routes, target port and health-check path independently.

**Cleanup:** To avoid ASG automatically recreating instances, delete or scale down the **lab ASG** deliberately before terminating instances. Remove ALB/listeners/rules and target groups in dependency order; delete launch templates after groups stop using them. See [cleanup](../../docs/cleanup.md). Next: [Day 8](../day-08-monitoring/README.md).
