# Paranoid routing

How hard to question an assumption, a decision or an implementation: in proportion to what happens if it is wrong. Apply this while building, not as a CI stage.

Weigh the consequences (money, security, privacy, data loss, architecture), how reversible it is, how complex, and how much evidence you already have.

| Level | When | Do |
| --- | --- | --- |
| Checks | Reversible, understood, covered by tests | Run the tests of the changed behavior |
| Doubt | New logic, a boundary between parts, or an assumption nothing verifies | Also name the assumption and try to disprove it with a test, the code or the documentation |
| Independent review | Serious or irreversible consequences and real uncertainty left | Also ask the `reviewer` subagent once, with the artifact and the contract |

| If the change touches | Then |
| --- | --- |
| Accounts or authorization | Enforce on the server and test cross-account access |
| Billing | Test failed communication, repeated events and idempotency |
| Personal data | Identify access and retention requirements and get human review |
| Dependencies | Check need, lockfiles, transitive dependencies and advisories |
| Migrations or deletion of data | Check what is lost and how to go back |

- Prefer a command that settles the doubt over more reasoning.
- Check each finding of a reviewer against the code. One more round only if you changed something material; no reviewer of the reviewer.
- Stop when the evidence supports the decision within the scope you state.
- Without the subagent, review it yourself and say that it was not independent.

Changing authentication, billing, personal data handling or dependencies, deleting data, publishing and deploying need a person's authorization first.
