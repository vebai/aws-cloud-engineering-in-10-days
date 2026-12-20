# Day 10 — Operational recovery and full cleanup

**Objective:** Practise evidence-driven diagnosis and verify that every resource created for the learning journey has been removed when no longer needed.

**Where to run:** Mac/Linux or CloudShell for AWS inventory and deletion; EC2 Session Manager for instance logs **before** terminating EC2. **Guides:** [complete cleanup](../../docs/cleanup.md), [troubleshooting](../../docs/troubleshooting.md).

1. Confirm account/Region and inspect inventory:
   ```bash
   # Select the Region for the AWS lab operations.
   export AWS_REGION=eu-west-2
   # Show the actual AWS account and caller; stop if they are not your lab identity.
   aws sts get-caller-identity
   # Inspect selected live resources in the Region; this is not a deletion list.
   ./validation/inventory-resources.sh
   ```
2. Compare actual resources with your **private ledger**. The inventory is read-only and **not** exhaustive: add S3, IAM, EBS, Elastic IPs, target groups, NAT gateways, snapshots, ECR and other Regions where applicable.
3. For any broken application, follow the boundary: client → ALB → target group → instance network → Nginx process → application response. If the lab's ALB/instance still exists, use the [Day 7](../day-07-load-balancing/README.md) local checks and the [Day 6](../day-06-application/README.md) remote checks to distinguish service state from reachability. Gather AWS resource state and Linux logs; change only the smallest justified element and verify again. For example, from the **EC2 Session Manager shell** on the affected lab host:
   ```bash
   # Check whether the Shop service is active.
   sudo systemctl is-active nginx
   # Check the local endpoint without the ALB.
   curl -i --connect-timeout 5 --max-time 10 http://127.0.0.1/healthz
   # Inspect recent service log entries.
   sudo journalctl -u nginx -n 50 --no-pager
   # Return to the local terminal before using AWS CLI.
   exit
   ```
   Healthy evidence: `active`, HTTP 200 and `ok`. Capture actual failures before making changes. Re-run the original failing workflow after a repair; a successful restart alone does not prove customer recovery.
4. Follow [docs/cleanup.md](../../docs/cleanup.md), **including the dependency order and final verification checks**. Use [the private evidence ledger](../../docs/evidence.md) to account for each resource. After removing resources, return to your **local terminal**:
   ```bash
   # Confirm the same AWS account and Region before checking results.
   aws sts get-caller-identity
   # Repeat the regional read-only inventory and compare it with the original ledger.
   ./validation/inventory-resources.sh
   ```
   Inventory may still display unrelated resources. Confirm each lab-owned resource's deletion using the detailed service checks in the cleanup guide. AWS cost reporting may lag actual deletion.

**Success criteria:** Service checks have attributable evidence, cleanup commands target only resources recorded for this lab, deletion has been independently confirmed and any remaining resource is explained. Next: return to [repository contents](../../README.md).
