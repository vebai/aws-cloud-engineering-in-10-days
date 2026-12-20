# Day 8 — CloudWatch logging and evidence

**Objective:** Ship Nginx access/error logs from a working EC2 instance to CloudWatch, verify their arrival and apply three-day retention.

**Where to run:** Configuration is in the repository in your **local terminal or CloudShell**, but installing the agent and setting its configuration happens **inside EC2 Session Manager**. **File:** [`cloudwatch-agent.json`](cloudwatch-agent.json).

1. **IAM and cost preflight (Mac/CloudShell):** Inspect the instance profile role before configuring the agent. `AmazonSSMManagedInstanceCore` permits Session Manager access, **not** CloudWatch Logs delivery. A dedicated lab role may use AWS-managed `CloudWatchAgentServerPolicy`, or a narrowly scoped policy granting the actions needed for this configuration. Never amend a shared role without checking its other workloads. In particular, publishing requires `logs:PutLogEvents` and stream creation may require `logs:CreateLogStream`; the agent may call `logs:DescribeLogGroups` and apply retention (`logs:PutRetentionPolicy`). Creating groups requires `logs:CreateLogGroup` unless an administrator creates them first. If managing a temporary policy, keep its name and removal instructions in your private lab ledger. **Do not publish account-specific policy ARNs in this repo.**

   For a controlled least-privilege lab, an administrator can pre-create the two dedicated log groups and set retention from Mac/CloudShell (first confirm these names are not shared):
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Show the actual AWS account and caller; stop if they are not your lab identity.
   aws sts get-caller-identity
   # Create the named dedicated lab log group after confirming it does not already exist.
   aws logs create-log-group --log-group-name /shop-dev/nginx/access --region "$AWS_REGION"
   # Create the named dedicated lab log group after confirming it does not already exist.
   aws logs create-log-group --log-group-name /shop-dev/nginx/error --region "$AWS_REGION"
   # Apply the same retention to both dedicated lab groups.
   for group in /shop-dev/nginx/access /shop-dev/nginx/error; do
     # Set this confirmed lab log group to three-day retention.
     aws logs put-retention-policy --log-group-name "$group" --retention-in-days 3 --region "$AWS_REGION"
   done
   ```
   Group creation is optional if the agent has permission to create its own groups. If a group already exists, do not blindly recreate or delete it: inspect ownership and retention. Grant the instance role `logs:DescribeLogGroups` (resource `*`) and log-stream creation/publishing permissions scoped to the two dedicated groups. See [AWS IAM documentation](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/create-iam-roles-for-cloudwatch-agent.html).

2. Review the JSON: it collects `/var/log/nginx/access.log` and `/var/log/nginx/error.log` into `/shop-dev/nginx/access` and `/shop-dev/nginx/error`. Ensure your EC2 role allows CloudWatch Agent to create log streams and put log events. Creating groups or setting retention may require additional permissions. Confirm Region and account first.
3. On **EC2**, install the agent if not already present. For Amazon Linux 2023:
   ```bash
   # Install the CloudWatch Agent package on Amazon Linux 2023.
   sudo dnf install -y amazon-cloudwatch-agent
   # Confirm the agent control utility is executable (success may produce no output).
   sudo test -x /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl
   ```
   On other supported AMIs follow the official AWS install guide; do not assume `dnf` is available.
4. **Transfer the configuration to EC2:** in an EC2 Session Manager shell, use a text editor such as `sudo vi /tmp/shop-cloudwatch-agent.json` and paste the **complete raw JSON** from [`cloudwatch-agent.json`](cloudwatch-agent.json); save it. (A local `cp` of this repo file will **not** work in Session Manager unless the repository was independently transferred to EC2.) For automated transfer, use your organisation's approved S3/SSM process with the corresponding instance-role permissions.
5. Still **on EC2**:
   ```bash
   # Check the transferred file has valid JSON syntax.
   sudo python3 -m json.tool /tmp/shop-cloudwatch-agent.json >/dev/null
   # Ensure the agent configuration directory exists.
   sudo mkdir -p /opt/aws/amazon-cloudwatch-agent/etc
   # Copy the validated JSON into the agent configuration directory on EC2.
   sudo cp /tmp/shop-cloudwatch-agent.json /opt/aws/amazon-cloudwatch-agent/etc/shop-cloudwatch-agent.json
   # Load the configuration file and start the agent in EC2 mode.
   sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/shop-cloudwatch-agent.json
   # Read the running agent and configuration status.
   sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a status -m ec2
   # Request the Shop catalogue directly from Nginx.
   curl -fsS http://127.0.0.1/
   # Inspect recent agent messages, including IAM or delivery failures.
   sudo tail -n 50 /opt/aws/amazon-cloudwatch-agent/logs/amazon-cloudwatch-agent.log
   ```
6. Exit the remote session. **On Mac/CloudShell** (read-only), check both log groups, streams and recent access events in your selected Region:
   ```bash
   # Check log-group names and retention settings in the chosen Region.
   aws logs describe-log-groups --log-group-name-prefix /shop-dev/nginx/ --region "$AWS_REGION" --query 'logGroups[].{Name:logGroupName,Retention:retentionInDays}' --output table
   # Inspect streams and latest event timestamps in the named group.
   aws logs describe-log-streams --log-group-name /shop-dev/nginx/access --region "$AWS_REGION" --query 'logStreams[].{Stream:logStreamName,LastEvent:lastEventTimestamp}' --output table
   # Inspect streams and latest event timestamps in the named group.
   aws logs describe-log-streams --log-group-name /shop-dev/nginx/error --region "$AWS_REGION" --query 'logStreams[].{Stream:logStreamName,LastEvent:lastEventTimestamp}' --output table
   # Read recent access events to confirm actual ingestion.
   aws logs tail /shop-dev/nginx/access --since 15m --region "$AWS_REGION"
   ```
   If retention is not `3`, and **only if you have permission and the groups belong to this lab**, set it explicitly:
   ```bash
   # Set this confirmed lab log group to three-day retention.
   aws logs put-retention-policy --log-group-name /shop-dev/nginx/access --retention-in-days 3 --region "$AWS_REGION"
   # Set this confirmed lab log group to three-day retention.
   aws logs put-retention-policy --log-group-name /shop-dev/nginx/error --retention-in-days 3 --region "$AWS_REGION"
   ```
7. **Verify:** the agent status reports `running` with a configured state; both lab log groups show retention `3`; recent access events include the current instance stream and HTTP 200 after a request. The error group may initially lack a stream or events if Nginx has not emitted errors. Check group/stream state and agent logs separately; do not invent a failure to force an error event. Missing events require checking IAM, Region, files, service state and the agent log.

**Cleanup:** When no further monitoring exercise needs the agent, run the following **inside the EC2 Session Manager shell** on the actual lab instance:

```bash
# Stop the agent so it no longer publishes new log events from this host.
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a stop -m ec2
# Confirm the agent is stopped before removing lab-owned log groups.
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a status -m ec2
# Leave EC2 before managing AWS resources.
exit
```

After preserving needed evidence, delete only the two dedicated lab log groups from your **local terminal / CloudShell**. Remove only the temporary IAM grant you added for this exercise, if applicable. See [cleanup](../../docs/cleanup.md). Next: [Day 9](../day-09-infrastructure-as-code/README.md).

## When the agent is running but CloudWatch has no events

**Key decision rule:** a successful agent `status` command proves process state, not successful ingestion. Verify each boundary: Nginx writes local access logs → agent reads them → IAM authorises log publication → CloudWatch stores events.

On **EC2 Session Manager**:
```bash
# Generate a local HTTP request to produce a new access log event.
curl -fsS http://127.0.0.1/ >/dev/null
# Verify the new request was written to the local access log.
sudo tail -n 10 /var/log/nginx/access.log
# Inspect recent agent messages, including IAM or delivery failures.
sudo tail -n 50 /opt/aws/amazon-cloudwatch-agent/logs/amazon-cloudwatch-agent.log
```

If the agent log contains `AccessDeniedException` for `logs:PutLogEvents` or `logs:DescribeLogGroups`, verify the **instance role**, not your local AWS CLI user's permissions. Reconcile only the missing permissions using a dedicated lab role or an approved temporary least-privilege policy. After IAM propagation, restart the agent, generate new requests and inspect CloudWatch again. If there is no `AccessDeniedException`, confirm the Region, log-group names, file paths and network access to CloudWatch Logs.

Exit the remote session before returning to **Mac/CloudShell**:
```bash
# Check log-group names and retention settings in the chosen Region.
aws logs describe-log-groups --log-group-name-prefix /shop-dev/nginx/ --region "$AWS_REGION" --query 'logGroups[].{Name:logGroupName,Retention:retentionInDays}' --output table
# Read recent access events to confirm actual ingestion.
aws logs tail /shop-dev/nginx/access --since 15m --region "$AWS_REGION"
```

An empty error log is possible when Nginx has not logged an error. Verify its group/stream independently rather than inventing an error. Before cleanup, preserve needed evidence; then remove any temporary inline IAM policy, terminate the **specific** lab EC2 instance, remove its **dedicated** security group and delete only lab-owned log groups using [the cleanup guide](../../docs/cleanup.md).
