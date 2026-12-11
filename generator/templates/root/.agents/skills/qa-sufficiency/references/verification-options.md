# Verification options

Use this catalog to identify failure classes relevant to the change. The labels can overlap: one check may address several classes, and listing a class does not imply the project has a tool or pipeline for it. Select by a concrete failure and acceptance criterion, not by a quota. Prefer repeatable checks; report nondeterministic measurements and their variation honestly.


Read only the topics relevant to the affected behavior and its risks:

- [Backend](backend.md): APIs, data, jobs, concurrency and authorization.
- [Frontend](frontend.md): user interactions, rendering, accessibility and targets.
- [Shared and system](shared.md): contracts, workflows, boundaries and environments.
- [Performance](performance.md): workloads, resource use and comparable measurements.
- [Security and privacy](security.md): trust boundaries, abuse, data and supply chain.
- [Reliability and resilience](reliability.md): failures, interruption and recovery.
- [Architecture and code quality](architecture.md): structure, dependencies and static checks.
- [Verification of verification](meta-verification.md): assertions, oracles and gate behavior.
- [Deployment and operations](operations.md): packages, installation, upgrades and observability.

## Change examples

These are prompts for selecting checks, not universal requirements:

| Change | Plausible checks |
| --- | --- |
| Button color | Component, visual and accessibility, including contrast in relevant states |
| Business rule | Unit, property, integration and regression |
| REST endpoint | API, consumer/provider contract, authorization and integration |
| Payments | Idempotency, concurrency, security and fault injection |
| Database migration | Migration, integrity and recovery |
| Algorithm optimization | Benchmark, scalability and regression |
| Dependency update | Supply chain, compatibility and integration |
| Architectural refactor | Boundaries, regression and contracts |
| Release | End-to-end, packaging, installation and rollback |

## When checks may run

- **Development:** fast feedback and targeted checks.
- **Pre-commit:** formatting, lint and fast static checks where configured.
- **Pull request:** relevant functional, integration and security checks.
- **Nightly:** longer fuzz, mutation, stress or benchmarks where useful and configured.
- **Release:** acceptance, packaging, installation and recovery as applicable.
- **Production:** safe, authorized observability and operational checks.

These are possible placements, not claims that automation exists. A later stage does not excuse a mandatory earlier gate. Consider cost, available environments, ownership and feedback time before adding infrastructure or deferring verification.
