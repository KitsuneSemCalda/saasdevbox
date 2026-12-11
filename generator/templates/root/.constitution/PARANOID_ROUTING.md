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

## Select verification by risk

Use `qa-sufficiency` to identify the failure, existing evidence and smallest checks that can detect it. The examples below are starting points, not an exhaustive checklist or proof of coverage. Keep all checks required by the project and its exception process; risk routing can add checks, not disable them. Report missing tools, unrun checks and residual risk.

| Change | Examples of additional checks when relevant |
| --- | --- |
| Button color | Component, visual and accessibility, including contrast |
| Business rule | Unit, property, integration and regression |
| REST endpoint | API, contract, authorization and integration |
| Payment | Idempotency, concurrency, security and fault injection |
| Database migration | Migration, data integrity and recovery |
| Algorithm optimization | Benchmark, scalability and regression |
| Dependency update | Supply chain, compatibility and integration |
| Architectural refactoring | Architecture boundaries, regression and contract |
| Release | End-to-end, packaging, installation and rollback |

Choose when checks run based on feedback time and actual project infrastructure: fast targeted checks during development; formatting, lint and quick static checks before a commit; relevant functional, integration and security checks for a pull request; longer fuzzing, mutation, stress and benchmarks in scheduled runs when justified; acceptance, packaging, installation and recovery at release; safe operational checks and observability in production. These are candidates, not claims that a hook, workflow, schedule or production system exists. Do not publish, deploy, inject faults or modify production without the required authorization.

Changing authentication, billing, personal data handling or dependencies, deleting data, publishing and deploying need a person's authorization first.
