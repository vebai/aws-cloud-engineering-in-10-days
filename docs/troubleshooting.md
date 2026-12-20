# Troubleshooting by boundary

**Where to run:** AWS CLI and ALB checks belong in your local terminal / CloudShell. Linux process, port and log checks belong in the EC2 Session Manager shell. See [execution context](setup.md#1-decide-where-each-command-runs); use the actual lab resource IDs.

| Symptom | Inspect | Decide |
| --- | --- | --- |
| CLI `AccessDenied` | Caller identity, Region, IAM policies and permissions boundary | Fix only missing permission; do not grant blanket admin |
| EC2 user data did not finish | `sudo tail -n 50 /var/log/cloud-init-output.log`, `sudo tail -n 50 /var/log/shop-bootstrap.log` | Check package manager, role, network and exit status |
| Nginx absent or inactive | `sudo systemctl status nginx`, `sudo nginx -t` | Correct configuration then restart |
| Local health fails | `curl -v http://127.0.0.1/healthz`, `sudo ss -lntp` | Check process, port and vhost |
| ALB fails, localhost works | target health, listener, ALB and instance security groups, subnet routes | Determine the failing request boundary |
| ASG replaces instance | scaling activities, lifecycle state, EC2 and target health | Confirm the *replacement* is serving, not just created |
| No CloudWatch data | agent status and logs, instance role, log group Region | Verify data pipeline and write/retention permissions |
| Direct private EC2 address times out | intended network topology | This can be expected; inspect through SSM / ALB |
| Stack deletion blocked | stack events, attached dependencies | Remove dependencies in a deliberate order |

Avoid treating one green signal as proof that the entire application path is healthy. Collect independent evidence.

## Diagnosis and recovery checklist

1. Establish the intended identity, Region, and healthy baseline.
2. Record the original symptom and the command/error that exposes it.
3. Test each boundary independently. For instance, an EC2 instance can be running while Nginx has stopped; a CloudWatch Agent can run while IAM rejects log publication.
4. Change only the smallest setting justified by the evidence.
5. Repeat the exact original failing check, then check related components.
6. Record the actual result in your [private evidence ledger](evidence.md) and clean up the resources when finished.

Use the [Day 6 service checks](../days/day-06-application/README.md), [Day 7 target evidence](../days/day-07-load-balancing/README.md) and [Day 8 log-delivery diagnosis](../days/day-08-monitoring/README.md#when-the-agent-is-running-but-cloudwatch-has-no-events) for concrete commands.
