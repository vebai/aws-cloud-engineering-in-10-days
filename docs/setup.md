# Account setup, authentication and execution context

## 1. Decide where each command runs

| Terminal | Run here | Credentials |
| --- | --- | --- |
| Local macOS / Linux | `git`, validation, AWS CLI, CloudFormation, local `curl` to public ALB | Your configured AWS profile or temporary identity |
| AWS CloudShell | AWS CLI control-plane commands and repository files if cloned there | CloudShell session's AWS identity |
| EC2 Session Manager shell | `curl localhost`, `sudo systemctl`, `sudo tail`, `sudo ss`, CloudWatch Agent installation | Instance role; often signed in as `ssm-user` |

**Do not paste local terminal commands into EC2 blindly.** A Session Manager shell normally does not have your laptop files, and an instance role has different permissions from your administrative AWS identity.

### Open and leave a remote EC2 shell

**Local terminal / CloudShell** (only when the instance is online in Systems Manager): find the actual lab instance in the EC2 Console. The AWS CLI needs the [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html) for a CLI session.

```bash
# Set the verified deployment Region for this shell.
export AWS_REGION=eu-west-2
# Confirm the AWS account matches the intended lab.
aws sts get-caller-identity
# Replace the placeholder with the intended lab instance ID.
export INSTANCE_ID=i-REPLACE_ME
# Connect to the instance in the verified Region.
aws ssm start-session --target "$INSTANCE_ID" --region "$AWS_REGION"
```

Alternatively, choose EC2 → Instances → your lab instance → Connect → Session Manager in the Console. **Inside the remote EC2 shell**:

```bash
# Identify the remote machine and current operating-system user.
hostname
# Identify the actual run-as user (commonly ssm-user).
whoami
# Leave the remote shell and return to local commands.
exit
```

A different prompt or user name can be normal. Verify the host against your lab, and do not run local AWS scripts remotely. The repository files do not automatically exist inside EC2.

## 2. Authenticate locally or in CloudShell

Recommended for organisational accounts: AWS IAM Identity Center (SSO). Run these commands in your local terminal (CloudShell normally already has credential context):
```bash
# Configure an authorised IAM Identity Center profile.
aws configure sso --profile cloud-lab
# Obtain temporary credentials for that profile.
aws sso login --profile cloud-lab
# Select the authorised profile in this shell.
export AWS_PROFILE=cloud-lab
```

Use an approved IAM role or other short-lived credential mechanism if Identity Center is unavailable. Some recent AWS CLI versions support `aws login` with additional permissions; do not presume it is enabled for your account. **Do not create root or long-lived IAM access keys for this course.**

## 3. Confirm account, Region and CLI

```bash
# Select the Region for the AWS lab operations.
export AWS_REGION=eu-west-2
# Confirm AWS CLI v2 is available.
aws --version
# Show the actual AWS account and caller; stop if they are not your lab identity.
aws sts get-caller-identity
# Inspect the active credential and Region sources (masked values).
aws configure list
# Check the active caller and requested Region using read-only AWS APIs.
./validation/validate-aws.sh
```

Read the returned **Account** and **Arn** before creating resources. Select the same Region in the Console. The preflight checks identity and Region availability; it does not test every permission, service quota or resource dependency. Run these commands from repository root. If you use a named profile, set `AWS_PROFILE` before any action. `aws configure list` may contain source metadata; never share secrets.

## 4. Cost boundary and resource ledger

Choose disposable names; record resource type, actual ID, AWS account, Region, creator, dependency and cleanup result in a **private** ledger. Use [the private resource and evidence ledger](evidence.md). Review the Billing console before starting; enable budgets/alerts if permitted. Budgets are not spending caps.

## 5. Recommended session sequence

```bash
# Run offline source checks without calling AWS.
./validation/validate-repo.sh
# Run the standard-library tests for the reader assets.
python3 -m unittest discover -s tests -v
# Check the active caller and requested Region using read-only AWS APIs.
./validation/validate-aws.sh
# Inspect selected live resources in the Region; this is not a deletion list.
./validation/inventory-resources.sh
```

The inventory is **read-only** and not exhaustive. Before leaving the lab, open [cleanup](cleanup.md). AWS account and Region may differ between commands when using profiles, so repeat `aws sts get-caller-identity` whenever you switch sessions.
