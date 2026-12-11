# 0028: Design and verification methods selected by risk

Date: 2026-12-10. Requested by the maintainer.

## Context

The generated project already has skills for refactoring, interface design, accessibility, visual verification, security and performance. It has no general method for applying code design principles to new and changed code, nor a way to assess verification across the requested failure classes. The maintainer also wants `clitacks` to discover useful CLI commands and one-liners from manual and TLDR pages.

## Choice

Require `code-design` and `qa-sufficiency` for code changes in the agent routing, alongside the existing required skills. `code-design` applies Clean Code, SOLID, Clean Architecture and design patterns to the affected code, with proportionate boundaries and a direct alternative. `qa-sufficiency` maps plausible failures to evidence and keeps a separately loaded catalog of test categories, including Flutter and the Go/Templ/HTMX/Alpine/Tailwind web stack (Fake-React), performance, security, resilience, operations and verification of the verifiers.

Extend `ui-design` to check user flows, feedback, recovery and relevant states; keep accessibility and visual verification in their existing skills. Extend `clitacks` to consult available manual and TLDR pages, check examples against the installed tool and consider safety, scope and legibility. Neither tool is required to be installed or fetched to use the skill.

Paranoid routing adds checks and scrutiny according to risk; it cannot disable a project-required check. Candidate development, pre-commit, pull request, scheduled, release and production stages describe possible placement, not implemented automation. A skill or routing instruction cannot grant access, authorize destructive actions or guarantee an agent follows it.

## Alternatives and sources

- Make every category a mandatory test for every change: rejected because many categories do not apply to a given failure or environment and infrastructure would be added without a demonstrated benefit.
- Extend only `principled-refactoring`: rejected because its existing scope is behavior-preserving structural work; new code and verification assessment need discoverable, distinct methods. Reuse the existing specialized skills instead of duplicating them.
- Enforce the new method with hooks, new scanners and CI schedules: deferred until the concrete checks, available environments and costs justify each addition. Existing mandatory checks remain authoritative.

[NIST's guidance on developer verification](https://www.nist.gov/itl/executive-order-14028-improving-nations-cybersecurity/software-supply-chain-security-guidance-2) describes verification as a combination of practices across the software lifecycle; it does not imply that a single scanner or universal list proves correctness. [Martin Fowler's discussion of test shapes](https://martinfowler.com/articles/2021-test-shapes.html) describes alternative distributions of tests and supports choosing a portfolio for the system, rather than enforcing one fixed test count. The original sources for the design lenses are listed in `code-design/SOURCE.md`.

## Consequences and revisit

The skills are instructions, not mechanical enforcement. A skill can be selected but not read or correctly applied: the earlier [routing trial](../evidence/2026-12-09-skill-routing-trial.md) does not validate these additions. One independent agent used the QA skill to plan checks for a payment timeout and retry: its plan included idempotency, concurrent retries and a deliberate defect, and distinguished a fake provider from the unavailable real sandbox. This was a plan-only exercise, not a test execution or proof of reliability. Copies already created in other projects are not automatically updated. Test catalogs and stage names do not mean corresponding checks or infrastructure exist. Revisit after representative implementation tasks show which instructions change decisions, catch defects, produce unnecessary work or fail to be followed. Add deterministic enforcement only for a specific boundary or failure with evidence that it is worth its cost.

Verification on 2026-12-10: the skill metadata validator passed for all four new or changed skills; `ruby test/generator_test.rb` passed (67 runs, 1,530 assertions), including copying the new skills and QA reference into an existing repository. Both container images built. The full `test/pilot.sh` stopped in `test/shell_test.sh`: its checks for reading host Git settings using `git config --global` returned empty, so the database and generated-project stages did not run. A separate isolated local Git experiment returned the included host value for normal lookup and `--global --includes`, but not for `--global` alone. This points to the interaction with decision 0027's Git configuration; it does not establish the intended behavior or fix the failing pilot. The earlier routing trial remains the only recorded real-agent discovery evidence; no real agent implementation run was performed for these skills.
