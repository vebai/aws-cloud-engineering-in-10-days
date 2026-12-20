# Day 2 — IAM and the AWS CLI

**Objective:** Confirm *which principal* executes each API call and work with short-lived credentials without granting unnecessary permissions.

**Where to run:** Mac/Linux terminal or CloudShell, **from the repository root**. **Files:** [`create-lab-user.sh`](create-lab-user.sh) (optional, guarded), [setup](../../docs/setup.md).

1. Follow [account setup](../../docs/setup.md); prefer IAM Identity Center or another approved role-based sign-in.
2. Inspect the identity and CLI settings:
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
3. **Optional only if your book lab requires an IAM user:** inspect [`create-lab-user.sh`](create-lab-user.sh), then preview the command from your local terminal:
   ```bash
   # Set a deliberate, unique lab name; replace the example if already used.
   export LAB_USER_NAME=cloud-engineering-lab-reader
   # Preview the requested creation without calling AWS.
   bash days/day-02-iam-and-cli/create-lab-user.sh
   ```
   Expected: a dry-run message containing the intended name. Before creating anything, check that the name is not assigned to someone else. Only if the exercise requires it and you are authorised:
   ```bash
   # Create a global IAM user only after reviewing the caller and typing CREATE.
   bash days/day-02-iam-and-cli/create-lab-user.sh --create
   # Inspect the exact user that the optional exercise created.
   aws iam get-user --user-name "$LAB_USER_NAME"
   ```
   The helper creates **no access keys, policies or console password**. It does not grant the user permission to deploy AWS resources. Keep the authorising role separate.
4. **Verify:** the ARN identifies your actual current principal, the account matches your sandbox, and the preflight verifies the requested Region. The optional user is a separate identity, not the caller unless separately authenticated. Avoid printing, sharing or committing credentials.

**Cleanup:** If you intentionally created the optional user and confirmed no policies, groups, keys, passwords or other dependencies were added, delete it by exact name with `aws iam delete-user --user-name "$LAB_USER_NAME"` from your local terminal after confirming that variable contains the user you created. IAM is account-global; never delete unrelated users. See [full cleanup](../../docs/cleanup.md). Next: [Day 3](../day-03-ec2/README.md).
