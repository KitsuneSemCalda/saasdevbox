# 0014: A `verifier` subagent on a small model, as a pilot

Date: 2026-12-09. Requested by the maintainer, after asking whether every skill could become an agent so that simple work runs on cheaper models.

## Context

[Decision 0012](0012-skill-library.md) keeps skills in the session's context and model, and gives model choice to two subagents. The maintainer's hypothesis: small models for simple tasks and strong models for complex ones would spend fewer tokens overall.

## Choice

- Not every skill becomes an agent. Most skills (`ponytail`, `clitacks`, `security`, `personal-data`, `api-design`, the stack skills) constrain how code is written; as subagents they would see the work only after it is done, and each hand-off adds a brief, a return summary and re-reading of files.
- Only work that is self-contained, with a clear input and a short output, is a candidate. Pilot: `verifier`, which applies `visual-verification` (run the interface or its rendering tests, look at the result, report) on a small model: Claude `haiku`, low effort; Codex `gpt-6.1-terra` (described by the Codex catalog as efficient at visual understanding), low effort. It cannot edit project files.
- `researcher` (`skeptical-research`) already was such a subagent. It keeps the session's model: a strong model there is the user's session choice, and nothing measured says otherwise.
- `.constitution/SKILL_ROUTING.md` tells the agent to ask `verifier` after an interface change, and to apply the skill itself when the subagent is missing.

## Alternatives

- One subagent per skill: see above; also doubles the descriptions in every prompt, and Codex starts subagents only when asked.
- `model` in skill frontmatter: applies only when the user runs `/name` in Claude Code, and Codex does not document it.

## Consequences

- The cost hypothesis is **not measured**. A subagent also pays for its brief, its return and its own file reads, so total tokens may go up while the price per token goes down.
- A small model may report a screen as fine that is not. The verifier reports what it saw and what it could not see; the main agent keeps the decision.

## Verification

2026-12-09, one host:

- Tested: `test/generator_test.rb` (36 runs) checks that `verifier` references an existing skill in both formats.
- Real binaries, discovery only: Claude Code lists `verifier` in a project made from the templates; the Codex catalog contains `gpt-6.1-terra`. `test/skills_test.sh` was updated for three subagents but **not run** here (it needs the box image and an agents home).
- **Not done:** a run of the subagent on the configured models, the comparison with the session doing the same verification (tokens, price, missed defects), and whether the main agent delegates when it should.

## Revisit

After the comparison above on at least a Flutter golden failure and an end-to-end run. If the small model misses defects the session finds, or the total cost does not fall, remove `verifier` and the routing line.
