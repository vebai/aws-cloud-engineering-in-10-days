# Private resource and evidence ledger

Use a local notebook or a private file under `private/` (gitignored). **Do not commit resource IDs, account identifiers, credentials, IP addresses, private logs or personal data.** The tables below are a recording method, not claims of validated results.

## Record resources as you create them

| Day | Resource type / name | Actual ID | Region | Created by / dependencies | Cleanup status and evidence |
|---|---|---|---|---|---|
| | | | | | |

Record the intended AWS account privately first. For global IAM resources, record the account and mark the Region as global. For CloudFormation, record the owning stack as well as the physical resource. Reuse resources only when a later exercise deliberately requires them.

## Record evidence for each exercise

| Field | What to record |
|---|---|
| Context | Day, UTC timestamp, tool versions, intended account/Region (private), execution location |
| Expected | The guide's expected result and why it matters |
| Actual | Output/status, relevant redacted error or log, resource state |
| Diagnosis | First failed boundary, supported hypothesis, smallest justified correction |
| Verification | Actual result when repeating the original check; related service/target/log evidence |
| Cleanup | Deletion result, independent service check and any intentionally retained resources |

A read-only account inventory may contain unrelated services and is not comprehensive. Compare it with the ledger and check the services you actually used. Follow the [ordered cleanup guide](cleanup.md).
