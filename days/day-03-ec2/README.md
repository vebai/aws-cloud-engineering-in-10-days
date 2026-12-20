# Day 3 — Launch and inspect EC2

**Objective:** Bootstrap a disposable EC2 instance with Nginx and verify the same Shop catalogue and `/healthz` file used in the book.

**Where to run:** Mac/Linux or CloudShell for `aws` commands; EC2 **Session Manager** shell for Linux service checks. **Files:** [`user-data.sh`](user-data.sh), [`create-instance.sh`](create-instance.sh).

1. Confirm your Region and principal (`aws sts get-caller-identity`). Inspect [`user-data.sh`](user-data.sh); it targets Amazon Linux / `dnf` or `yum`-compatible AMIs, not Ubuntu. You need an AMI available in your Region, a subnet, a restrictive security group, and an existing IAM instance profile permitting Session Manager (normally AmazonSSMManagedInstanceCore) with outbound connectivity to SSM services. The repository **does not create** these dependencies. If you have not built a custom VPC yet, use an authorised existing lab network as directed by the book; Day 5’s VPC helper alone cannot provide the full EC2 network or internet connectivity. The instance needs outbound access for package installation as well as SSM registration.
2. From repository root, supply **your own** IDs and profile name:
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Set the actual Amazon Linux AMI ID for this Region.
   export AMI_ID=ami-REPLACE_ME
   # Set the actual authorised lab subnet ID.
   export SUBNET_ID=subnet-REPLACE_ME
   # Set the restrictive lab security group ID.
   export SECURITY_GROUP_ID=sg-REPLACE_ME
   # Set the real EC2 instance profile that permits SSM.
   export INSTANCE_PROFILE_NAME=REPLACE_ME
   # Preview the selected values and caller without creating an instance.
   bash days/day-03-ec2/create-instance.sh
   ```
   Review the dry-run information, then **only when ready for a billable deployment**:
   ```bash
   # Launch one billable instance only after review and interactive confirmation.
   bash days/day-03-ec2/create-instance.sh --create
   ```
   Type `CREATE` only after inspecting account, AMI, subnet, security group and pricing. Record the returned instance ID privately. The preview is not an EC2 API dry-run and does not check permissions/capacity; the actual launch can still fail. In the same **local terminal**, replace the instance ID below after a successful creation:
   ```bash
   # Set the exact ID returned by the launch, not an existing unrelated instance.
   export INSTANCE_ID=i-REPLACE_ME
   # Wait for the EC2 instance status check to report OK.
   aws ec2 wait instance-status-ok --instance-ids "$INSTANCE_ID" --region "$AWS_REGION"
   # Wait for the underlying EC2 system status check to report OK.
   aws ec2 wait system-status-ok --instance-ids "$INSTANCE_ID" --region "$AWS_REGION"
   # Check that the specific instance has registered online with Systems Manager.
   aws ssm describe-instance-information --filters "Key=InstanceIds,Values=$INSTANCE_ID" --region "$AWS_REGION" --query 'InstanceInformationList[].{Instance:InstanceId,Ping:PingStatus}' --output table
   ```
   EC2 status checks can pass before cloud-init or SSM registration finishes. Repeat the read-only SSM query until the intended instance is `Online`, or investigate connectivity/role permissions. An SSM-managed instance must have role permissions and SSM network connectivity; you can connect through EC2 Console → Instances → Connect → Session Manager when ready.
3. **Execution boundary:** Your Mac prompt is not the instance shell. In the AWS Console select EC2 → Instances → your lab instance → Connect → Session Manager → Connect. Run `whoami` and `hostname` to confirm the operating-system user and remote host. Session Manager often uses `ssm-user`, but your account may configure a different run-as user. Do not run `sudo nginx -t` on your Mac. **On the instance, inside Session Manager**:
   ```bash
   # Show the actual remote operating-system user.
   whoami
   # Identify the remote EC2 host.
   hostname
   # Read the recent cloud-init bootstrap output.
   sudo tail -n 50 /var/log/cloud-init-output.log
   # Read the dedicated bootstrap log for installation and HTTP checks.
   sudo tail -n 50 /var/log/shop-bootstrap.log
   # Inspect Nginx service status and recent service messages.
   sudo systemctl status nginx --no-pager
   # Validate Nginx syntax and referenced configuration.
   sudo nginx -t
   # Inspect listening TCP sockets and the process using port 80.
   sudo ss -lntp | grep ':80'
   # Request the Shop catalogue directly from Nginx.
   curl -fsS http://127.0.0.1/
   # Verify the local health file responds successfully and contains ok.
   curl -fsS http://127.0.0.1/healthz
   ```
4. **Verify:** Nginx reports `active (running)`, `nginx -t` reports successful configuration syntax, port 80 has a listening socket, the catalogue includes Keyboard (£49), Mouse (£25) and Monitor (£189), and `/healthz` returns `ok`. Run `exit` to return to your local terminal (or terminate the browser session) before AWS CLI operations. Diagnose any bootstrap failure using root-owned logs with `sudo`. A private instance may intentionally have no direct internet-facing address.

**Source alignment:** The bootstrap writes the same catalogue as [`assets/shop/index.html`](../../assets/shop/index.html) and the same health response as [`assets/shop/healthz`](../../assets/shop/healthz). It uses the installed AMI Nginx default configuration. Before running `sudo`, confirm you are in the EC2 Session Manager Linux shell, not on your Mac.

**Cleanup:** If no longer needed by later days, terminate the **specific lab instance**, not a production instance: `aws ec2 terminate-instances --instance-ids "$INSTANCE_ID" --region "$AWS_REGION"`, then `aws ec2 wait instance-terminated --instance-ids "$INSTANCE_ID" --region "$AWS_REGION"` to check termination and inspect retained EBS volumes/IPs. Do not terminate an instance managed by an Auto Scaling group without first addressing the group. See [cleanup](../../docs/cleanup.md). Next: [Day 4](../day-04-storage/README.md).
