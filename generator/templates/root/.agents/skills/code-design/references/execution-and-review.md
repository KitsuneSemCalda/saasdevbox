# Execution and review of a design

For a multi-step or delegated change, express each consequential requirement as an observable result. Identify its owner or affected path, the verification that would distinguish correct from incorrect behavior, and dependencies on other work. Keep trivial changes lightweight. A plan records decisions and open questions needed to do the work; it need not prescribe each line of code.

For example, an objective to reject another account's record needs an access rule and a check that attempts the cross-account operation. A generic passing suite does not establish that the suite contains that check. A test that checks only a status code may also miss a data leak in the response. Use `qa-sufficiency` to choose and assess checks for the actual failure modes.

Before delegating, separate tasks that can proceed independently and name their shared interfaces and constraints. Work that edits the same state or relies on an unresolved contract may need coordination or sequential execution. A delegated report is a starting point: inspect its changes and relevant results before integrating them. Delegate only within the available tools and authorization; additional agents are not a substitute for checks.

Review the result against two questions:

1. **Objective:** Are the requested behavior, constraints and relevant integration points present? Is anything required missing or beyond the agreed scope?
2. **Implementation:** Do the design and tests address the actual contracts, plausible failure cases, security and maintenance costs? Is the evidence sufficient for each completion claim?

The same reviewer may consider both questions; use independent review where risk or project rules justify it. Report checks actually run, their outcome and scope, and material gaps. A check result applies to the state and environment in which it ran; rerun affected checks after later changes. A reference or agent report is not itself proof that a behavior works.
