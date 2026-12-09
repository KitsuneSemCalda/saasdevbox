# Paranoid routing

How hard to question an assumption, a decision or an implementation: in proportion to what happens if it is wrong. Apply this while building, not as a CI stage.

| If the change touches | Then |
| --- | --- |
| Accounts or authorization | Enforce on the server and test cross-account access |
| Billing | Test failed communication, repeated events and idempotency |
| Personal data | Identify access and retention requirements and get human review |
| Dependencies | Check need, lockfiles, transitive dependencies and advisories |
| Migrations or deletion of data | Check what is lost and how to go back |
| None of these | The tests of the changed behavior are enough |

Changing authentication, billing, personal data handling or dependencies, deleting data, publishing and deploying need a person's authorization first.
