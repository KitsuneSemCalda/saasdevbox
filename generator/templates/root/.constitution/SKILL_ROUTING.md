# Skill routing

Which method to apply. The project's skills are in `.agents/skills/` (Claude Code sees the same files in `.claude/skills/`). Choose them yourself; the user does not name them.

- Your tool lists each skill's description. Read a `SKILL.md` only when it applies, and its `references/` only when it points you there.
- Required for any change to code, every time: `ponytail`, `clitacks`, `code-design`, `qa-sufficiency` and the skill of the stack you are in. Apply design principles and assess verification in proportion to the change; keep the project's mandatory checks.
- `clitacks` is required before writing a file, migration, model, client, config or script by hand. Find the project's or the framework's own command (`--help`, `--dry-run`), run it, read what it produced, and hand-write only what it cannot do. Code written by hand that a command in this project could have produced is a defect.
- `skeptical-research` is required before you add, upgrade or choose a dependency, tool, generator, API, configuration or pattern, and before you rely on how one behaves from memory. Check the installed version, then the current official documentation and release notes, and prefer what is maintained today. An old version or a familiar pattern is not a reason; say what you checked and when. Size the pass to the choice: a line in the answer for a small one, a decision record for a significant one.
- Add the smallest set the task's consequences call for. Judge what the change does, not the words of the request: customer registration is also `security` and `personal-data`.
- After an interface change, ask the `verifier` subagent to run and look at it, with the changed screens and states. Without it, apply `visual-verification` yourself.

Starting points beyond the required ones. They are not a keyword match: judge what the change does, and use the smallest set that fits.

| The work | Skills | Subagent |
| --- | --- | --- |
| Endpoint, payload, error format or any contract others depend on | `api-design` | |
| Migration, backfill, rename, removing a column or data | `data-migrations` (and `data-lifecycle` when people's data is removed) | |
| Accounts, authorization, sessions, secrets, uploads, webhooks, outbound requests, billing | `security` | `reviewer` |
| Collecting, storing, showing, logging, exporting or sharing data about a person | `personal-data` | `reviewer` |
| Retention, deletion, account closure, a person's request | `data-lifecycle` | |
| High-risk processing, or an impact assessment is asked | `privacy-assessment` | |
| Anyone under 18 may use the product | `children-data` | |
| A suspected leak or exposed credential (at once) | `privacy-incident` | |
| A failing test, an error, intermittent behavior | `debugging` | |
| Slowness or a numeric performance target | `performance`; `algorithmic-project-review` to review a whole path | |
| Logs, metrics, traces or an audit trail | `observability` | |
| Documenting how the system works: architecture, parts, flows, operation, diagrams, guides | `system-docs` | |
| A screen or interaction, including reviewing UX | `ui-design`, `accessibility` | `verifier` |
| Assessing test coverage, checks or a verification plan | `qa-sufficiency` | |
| Restructuring code and keeping its behavior | `principled-refactoring` | |
| Judging a plan, test or code that an AI generated | `anti-ai-mediocrity` | |
| Independent review of a decision or diff | `adversarial-review` | `reviewer` |
| Reviewing a pull request before merge | `pr-audit` | |
| A broad technical assessment of the project | `software-project-analysis` | |
| A question whose answer changes a significant decision | `skeptical-research` | `researcher` |
- Decide again after reading the code, when something fails and when a new requirement appears.
- A skill never grants a tool, a permission, network access or an exception to a check. Where skills disagree, authorization, the sandbox and required checks come first, then the request and the facts of this code, then the more protective instruction. `ponytail` removes no safeguard.
- A missing skill, subagent or model is said, not silently replaced.

End your answer with one line, `Skills: name (why), ...`, so that the choice can be checked. Name the command `clitacks` ran and what `skeptical-research` verified, or say that you did not run them and why.
