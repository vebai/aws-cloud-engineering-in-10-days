# Validation boundaries

## Offline checks (no AWS credentials or AWS calls)

**Where to run:** Local terminal or AWS CloudShell from the repository root.

```bash
# Check Bash and JSON syntax, essential files, day guides, local links and YAML parse syntax when Ruby is available.
./validation/validate-repo.sh
# Test Shop assets, CloudWatch configuration, the Day 9 templates, read-only inventory, Bash examples and creation-helper preview/cancellation guards.
python3 -m unittest discover -s tests -v
```

Expected: the repository script reports `PASS offline validation; no AWS calls were made.`, and Python reports `OK`. Ruby is optional locally; the script reports if YAML parsing is skipped. Optional `cfn-lint` can check all five CloudFormation files. The [GitHub Actions workflow](.github/workflows/validate.yml) runs offline validation on pushes to main, pull requests and manual dispatch. It does not authenticate to AWS. The helper tests use a fake AWS executable to prove the preview and cancellation paths do not submit create requests.

## AWS preflight (read-only; requires AWS credentials and permission)

```bash
# Check the active AWS identity and requested Region.
./validation/validate-aws.sh
# Inspect selected resource categories in that Region.
./validation/inventory-resources.sh
```

Confirm the intended AWS account, ARN and Region. Inventory does not establish ownership or complete cleanup. CloudFormation `validate-template` can additionally validate a template through the AWS API, but does not deploy it.

These checks do **not** prove the complete architecture can be deployed in a new account. Each day has its own prerequisite and live verification steps. See [script reference](validation/README.md) and [cleanup](docs/cleanup.md).

## macOS Python environment

A shell prompt showing `(.venv)` does not prove that a working Python interpreter exists. If a previous environment was deleted, run `deactivate` (if available), `hash -r`, then `/usr/bin/python3 -m unittest discover -s tests -v`, or use the path from `command -v python3` after deactivation. A virtual environment is not required for these standard-library tests.

## Historical live AWS validation — 10 November 2026

Observed in one test account in `eu-west-2`: the optional VPC network CloudFormation stack reached `CREATE_COMPLETE` and was subsequently deleted. A disposable Amazon Linux 2023 EC2 instance registered with Session Manager; the Shop service and `/healthz` returned HTTP 200. Stopping Nginx produced connection refusal and restarting restored HTTP 200. The CloudWatch Agent configuration passed validation, but log delivery initially failed with IAM `AccessDeniedException` for `logs:PutLogEvents` and `logs:DescribeLogGroups`. After correcting the temporary IAM policy, HTTP 200 access events appeared in CloudWatch Logs and both dedicated groups reported three-day retention. The instance, security group, temporary policy and log groups were subsequently removed; final read-only checks found no available EBS volumes or allocated Elastic IP addresses in the tested Region.

**Scope and caveat:** These results predate final catalogue and Day 9 S3 template alignment. They do not demonstrate a fresh live deployment of the current user-data script or S3 template progression. Day 7's ALB/ASG was previously tested with the book's Console workflow rather than deployed by repository scripts. The standalone Day 9 security-group example was not live-deployed in that pass. Reader accounts, permissions, quotas, Regions and networking can differ. Repeat the documented live verification and cleanup checks for your own deployment; never treat an offline PASS as live AWS validation.
