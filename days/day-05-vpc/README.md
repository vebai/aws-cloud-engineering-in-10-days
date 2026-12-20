# Day 5 — VPC and network boundaries

**Objective:** Identify how VPCs, subnets, routes and security groups control traffic; observe the boundaries that separate a public ALB from private application instances.

**Where to run:** Mac/Linux terminal or CloudShell, from repository root. **File:** [`create-network.sh`](create-network.sh), which creates **one VPC only**, not a full network.

1. Confirm identity, Region and existing VPCs:
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Show the actual AWS account and caller; stop if they are not your lab identity.
   aws sts get-caller-identity
   # Inspect available VPC IDs, CIDRs and states.
   aws ec2 describe-vpcs --region "$AWS_REGION" --output table
   # Read subnet IDs and network associations.
   aws ec2 describe-subnets --region "$AWS_REGION" --output table
   ```
2. Review the [create-network script](create-network.sh) and preview it without deployment:
   ```bash
   # Preview the intended tagged VPC without creating it.
   bash days/day-05-vpc/create-network.sh
   ```
   It proposes `10.20.0.0/16` by default. Use a CIDR deliberately chosen for your isolated environment. Only when ready:
   ```bash
   # Create only the tagged VPC after reviewing the account/CIDR and typing CREATE.
   bash days/day-05-vpc/create-network.sh --create
   ```
   Record the returned VPC ID and do not repeat creation. For the intended VPC (replace the placeholder):
   ```bash
   # Select the actual lab VPC ID.
   export VPC_ID=vpc-REPLACE_ME
   # Check the VPC's CIDR and lifecycle state.
   aws ec2 describe-vpcs --vpc-ids "$VPC_ID" --region "$AWS_REGION" --query 'Vpcs[].{ID:VpcId,CIDR:CidrBlock,State:State}' --output table
   # List only the subnets belonging to that VPC.
   aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" --output table
   # Inspect the VPC route tables, including the main table.
   aws ec2 describe-route-tables --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" --output table
   # Inspect security groups in the same VPC.
   aws ec2 describe-security-groups --filters "Name=vpc-id,Values=$VPC_ID" --region "$AWS_REGION" --output table
   ```
   The VPC should become `available`; immediately after this helper runs, no custom subnets or public routes have been created. **Do not also deploy Day 9's independent VPC stack for the same intended network unless that duplication is deliberate.**
3. For public subnet routes and a full sample VPC topology, inspect [Day 9's network template](../day-09-infrastructure-as-code/shop-network.yaml). It creates two public subnets and an internet gateway but **no NAT gateway or private subnets**. A public route alone does not assign a public IPv4 address: the template disables automatic public-IP assignment on launch. Complete the book's private-subnet/ALB architecture separately; the repository does not silently provision it.
4. **Verify:** inspect VPC ID, subnet associations, route tables, security group sources and whether instances can reach required SSM endpoints. Prefer instance inbound HTTP from the ALB security group, not `0.0.0.0/0`.

**Cleanup:** Remove instances, load balancers, gateways, endpoints and VPC attachments before deleting dependent security groups/subnets/VPC. For an otherwise empty VPC created by this script: `aws ec2 delete-vpc --vpc-id "$VPC_ID" --region "$AWS_REGION"` after confirming the ID. See [cleanup](../../docs/cleanup.md). Next: [Day 6](../day-06-application/README.md).
