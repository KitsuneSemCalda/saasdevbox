---
name: qa-sufficiency
description: Assess or plan QA for software changes and releases using failure risks and required checks.
---

# QA sufficiency

Select verification that can detect consequential failures of this change, then establish what the results actually show. This applies across backend, Flutter and Fake-React frontend, and system boundaries; use the project's actual stack, tooling, supported platforms and contracts.

1. Identify the changed behavior, requirements, invariants, data and trust boundaries, supported environments, consequences of failure and existing required checks. Inspect the actual tests and their assertions before assuming a behavior is covered.
2. Map plausible failures to existing checks and their oracles. Use [verification options](references/verification-options.md) to select the relevant topic references and execution moments, including verification of the checks themselves. Read only the topics needed for this change. A category is an option for a failure mode, not a requirement to implement every test type. If a category is relevant but cannot be checked, record the gap and its impact.
3. Keep every mandatory project check and acceptance gate. Paranoid routing can add checks and independent review as risk rises; it cannot waive or disable required checks. Prefer deterministic, representative checks and isolated fixtures; do not mistake a mock for evidence about a real integration. Do not create tests that only repeat the implementation or mandate tests for every trivial reversible edit.
4. Run checks appropriate to the change and relevant failure paths. Prove a verifier can fail on representative incorrect behavior where risk justifies it, using positive and negative controls or a deliberate mutation when practical. Restore any intentional mutation and confirm the final state. Coverage alone does not prove assertions or correctness.
5. Connect the relevant acceptance criteria or failure modes to the checks and their actual outcomes. Report scope, environments, assumptions and remaining gaps. Distinguish checks performed from proposed future checks; do not claim an unrun nightly, release or production check exists or passed. If the required evidence is blocked, state the blocker rather than presenting the work as fully verified. Scale the record to the change; a small task need not produce a separate document.

Use existing project mechanisms before adding infrastructure; justify any additional tool by the failure class it detects, the cost and alternatives. Use `performance`, `security`, `visual-verification` and the relevant stack skills for their specialized methods when applicable. A skill does not grant authorization to install tools, test third-party services, deploy, inject faults or mutate production.

For the tradeoffs and ambiguous terminology behind test portfolios, see [Martin Fowler on test shapes](https://martinfowler.com/articles/2021-test-shapes.html); select checks for the actual risks rather than a fixed test ratio.
