# Day 1 — Orient yourself in AWS

**Objective:** Identify the AWS account and Region you will use, understand the cost boundary and establish a safe read-only baseline before deploying any resources.

**Where to run:** macOS/Linux terminal or AWS CloudShell, from the repository root. **Files:** [prerequisites](../../docs/prerequisites.md), [setup](../../docs/setup.md), [cleanup](../../docs/cleanup.md).

1. Install and verify `curl`, Git, Python and AWS CLI v2 using [prerequisites](../../docs/prerequisites.md).
2. Sign in using [setup instructions](../../docs/setup.md) and select `eu-west-2` or your intentionally chosen Region.
3. Run:
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Show the actual AWS account and caller; stop if they are not your lab identity.
   aws sts get-caller-identity
   # Inspect the active credential and Region sources (masked values).
   aws configure list
   # Run offline source checks without calling AWS.
   ./validation/validate-repo.sh
   # Check the active caller and requested Region using read-only AWS APIs.
   ./validation/validate-aws.sh
   # Inspect selected live resources in the Region; this is not a deletion list.
   ./validation/inventory-resources.sh
   ```
4. **Expected outcome:** The offline check prints `PASS offline validation; no AWS calls were made.` The AWS preflight prints `PASS read-only account and Region preflight.` after querying your credentials and requested Region. The inventory displays actual resources or empty sections; it does not label them as safe to delete. Record the correct account ID privately and confirm the Region. If any identity or permission check fails, stop before creating resources.
5. Create a [private resource and evidence ledger](../../docs/evidence.md) and familiarise yourself with the AWS Billing console and [cleanup order](../../docs/cleanup.md).

**Cleanup:** No lab resources are created by the commands above. Do not delete pre-existing inventory items. Next: [Day 2](../day-02-iam-and-cli/README.md).
