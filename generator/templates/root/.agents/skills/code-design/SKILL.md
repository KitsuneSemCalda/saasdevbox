---
name: code-design
description: Apply and review Clean Code, SOLID, Clean Architecture and design patterns on code changes or request.
---

# Code design

Use these principles as the default for the affected code. Inspect the existing path, its callers, contracts, data ownership and conventions first. Identify the behavior and constraints the design must preserve. Apply the principles to the actual problem, at a scale appropriate to the change; do not rewrite unrelated code.

## Write and review

- **Clean Code:** Make intent, responsibilities, control flow, ownership and consequential side effects clear. Keep related behavior together and remove duplication of the same rule when one owner can maintain it safely. Preserve validation, security, accessibility and meaningful error handling. Do not split functions or share helpers merely to meet a size limit or remove similar syntax.
- **SOLID:** Separate responsibilities that change for different reasons; consider extension points for actual variation; preserve substitutability including errors and invariants; keep interfaces suited to their clients; and protect high-level policy from volatile details when a real boundary benefits. Apply the concepts to modules and functions as well as classes. A direct call or conditional can be clearer than another interface.
- **Clean Architecture:** Locate business rules and their dependencies. Protect important policy from delivery and persistence details where that boundary is useful; source dependencies at such a boundary point toward the policy and boundary data should not expose outer implementation details. A small program may express this with ordinary modules. Do not add layers, ports, repositories or dependency injection solely to satisfy a diagram.
- **Design patterns:** Identify the recurring problem and its actual constraints before naming a pattern. Compare an appropriate existing project or framework mechanism and a direct function, conditional, data structure or module with the candidate pattern. Use the pattern only if its concrete benefit justifies extra types, indirection and maintenance. For example, a simple conditional may serve fixed variants; strategy may fit independently changing behaviors. Check that chosen patterns respect the project's established boundaries.

Before finishing, examine the changed path for obscured intent, broken responsibilities or contracts, inappropriate dependencies and unjustified abstractions. Correct relevant problems within the requested scope, then run the project's required checks and proportionate behavior and boundary checks. For an architectural decision, explain the problem, alternatives, tradeoffs and why the choice fits; record significant decisions as the project requires. A principle or pattern name alone is not evidence of quality.

For a nontrivial design choice, use the relevant questions and examples in [design boundaries](references/design-boundaries.md). For a multi-step objective or delegated work, use [execution and review](references/execution-and-review.md) to connect requirements to results and checks. These references supplement the principles above; load only what the task needs.

For behavior-preserving structural work, use `principled-refactoring` as well. A requested review without implementation remains read-only. These instructions do not grant permission to change external systems or weaken project checks.

## Further reading

For the original dependency-direction model when assessing a policy boundary, consult [The Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html); apply it in proportion to the project.
