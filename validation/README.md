# Reader script reference

**Where to run:** From the repository root in your local Bash terminal or AWS CloudShell, unless the table explicitly says otherwise. Use the intended lab account and Region. Read the matching day guide before invoking creation helpers.

| Script | Purpose | Inputs and expected evidence |
|---|---|---|
| [`validate-repo.sh`](validate-repo.sh) | Offline shell, JSON, file, Markdown link and YAML syntax checks. | No AWS credentials required. Prints a PASS summary; Ruby YAML syntax checking is skipped explicitly if Ruby is absent. |
| [`validate-aws.sh`](validate-aws.sh) | Read-only AWS caller and requested Region checks. | AWS CLI credentials and `AWS_REGION` (defaults to London). Review the returned identity; a PASS is not a permission or quota audit. |
| [`inventory-resources.sh`](inventory-resources.sh) | Read-only regional inventory for six service categories. | AWS credentials and chosen Region. Results include unrelated resources; not a deletion list or complete inventory. |
| [`create-lab-user.sh`](../days/day-02-iam-and-cli/create-lab-user.sh) | Optional global IAM user creation. | Preview without AWS calls; `--create` plus interactive `CREATE` creates a user without keys or policies. Optional `LAB_USER_NAME`. |
| [`create-instance.sh`](../days/day-03-ec2/create-instance.sh) | Preview and launch one EC2 instance with the supplied user data. | Requires `AMI_ID`, `SUBNET_ID`, `SECURITY_GROUP_ID`, `INSTANCE_PROFILE_NAME`; optional `INSTANCE_TYPE`. Preview checks identity, not the EC2 launch permissions. Creation requires `--create` and `CREATE`; record the instance ID. |
| [`user-data.sh`](../days/day-03-ec2/user-data.sh) | EC2 first-boot bootstrap script. | Executed by cloud-init on the Amazon Linux instance, **not your local terminal or an SSM manual step**. Installs Nginx, writes the Shop catalogue and health file, starts Nginx and tests local HTTP. |
| [`run-chapter.sh`](../days/day-04-storage/run-chapter.sh) | Read-only inspection of S3 bucket access, public-access block and encryption. | Set `BUCKET_NAME` to your own existing bucket. Read actual output; warnings about missing settings require investigation. |
| [`create-network.sh`](../days/day-05-vpc/create-network.sh) | Preview and create one tagged VPC, not a complete network. | Optional `VPC_CIDR` (defaults to 10.20.0.0/16). `--create` plus interactive `CREATE` required for creation. Save actual VPC ID. |

The CLI scripts perform exactly the operations documented here. The inventory is not exhaustive; the cleanup guide is deliberately manual. The book's Console labs create additional resources that these scripts do not provision.

See [execution context](../docs/setup.md), [the ten-day guides](../README.md#day-by-day-contents--clickable-guides), [validation scope](../VALIDATION.md) and [safe cleanup](../docs/cleanup.md).
