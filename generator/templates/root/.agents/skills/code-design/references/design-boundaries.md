# Design boundaries

Use these questions when a design choice has a concrete cost or failure mode. A lens suggests questions; it does not require an interface, a class, or a new layer.

## Intent and responsibilities

Trace an operation from its entry point to its effects. Can a reader find the rule, the state it owns, and the point where errors or mutations occur? Put an invariant under one owner when doing so prevents conflicting decisions. Similar-looking operations can embody different rules; sharing them prematurely couples changes that may need to diverge. Preserve meaningful validation and failure handling even if removing it would shorten the path.

For example, a function that validates a request, calculates a price, and sends a notification may be fine in a small command. If the price rule is needed in another delivery path, extracting that rule into a function may be enough; it does not by itself justify a service hierarchy.

## Contracts and dependencies

For each meaningful boundary, identify inputs, outputs, ownership, invariants, errors and side effects. Check callers and implementations against the same contract, including behavior on failure. A replacement that returns a plausible value but silently changes authorization, transaction or error semantics is not substitutable.

Where business policy must survive changes in delivery or storage, consider making the policy depend on boundary data and operations rather than framework-specific request or database objects. Compare a module with explicit inputs to a port or interface; use extra indirection only when it solves an actual coupling problem. Do not assume every application or data operation needs a repository or dependency injection.

## Patterns and simplicity

Name the varying behavior and who changes it. For a few stable alternatives, an explicit conditional or lookup can communicate the rule better than a pattern. Separately managed implementations with a shared contract may justify a strategy or adapter. Compare the maintenance, error handling and testing costs of both choices, and use existing framework mechanisms where they fit.

Choose the smallest complete design, not the fewest lines: include required failure handling, security, accessibility, data integrity and observability. Leave speculative extension points out; add one when concrete variation or requirements justify its cost. Use `ponytail` for the full simplicity method and `principled-refactoring` for a requested behavior-preserving refactor.
