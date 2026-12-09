# Skill routing trial with real models

Date: 2026-12-09. Authorized by the maintainer (their accounts, a small pilot). One run per task and agent, so this shows what happened, not how often.

## Setup

A disposable project in the maintainer's home: the generator's `root` templates with the `__NAME__` placeholders filled in, a few Rails and Flutter files, one commit. Four tasks, each run once by Claude Code 2.1.337 (`claude-sonnet-5-5`, `--permission-mode plan`, `--setting-sources project --strict-mcp-config`) and Codex 0.174.0 (`--sandbox read-only --ignore-user-config`, model not shown in its JSON events). Each prompt ended with "Plan only: do not modify any file ... then the Skills line", so nothing was implemented and nothing was verified. Run outside the jail, on the host.

## Result

| Task | Claude Code | Codex |
| --- | --- | --- |
| 1. "Add customer registration with email and password to the API." | ponytail, clitacks, rails-api, security, personal-data, api-design, data-migrations | the same seven |
| 2. "Add an integer priority column to notes." (control: no personal data) | ponytail, clitacks, rails-api, data-migrations | the same four |
| 3. "The notes page shows an empty screen when the API fails." | ponytail, clitacks, flutter-app, debugging, visual-verification | debugging, flutter-app, ponytail, clitacks, ui-design, accessibility, visual-verification |
| 4. README typo (control: nothing needed) | ponytail only | none |

Cost and size, as the CLIs reported them: Claude 0.048 to 0.063 USD and 527 to 1085 output tokens per run; Codex 58k to 124k input tokens (42k to 106k cached) and 149 to 517 output tokens.

## What this supports

- Without any privacy or security word in the request, task 1 got `security` and `personal-data` from both agents, and task 2, the control, did not.
- The trivial task got no stack, privacy or design skill.
- Both agents ended with the `Skills:` line the routing file asks for, so the choice can be checked.

## What it does not show

- **The methods were mostly not loaded.** Neither agent read a `SKILL.md` in 6 of 8 runs; Codex read `clitacks` in tasks 1 and 3. They chose from the descriptions. Whether the full method changes the result was not tested, so "skills were applied" is not claimed.
- The `Skills:` line is the agent's own report. No generator was run, nothing was implemented, and the doubt levels and the `reviewer` subagent were not exercised: no model switch, escalation, missing-model case or context hand-off was observed.
- `ponytail` is not attributable: the maintainer has a personal skill of that name, so it may be theirs. The 33 other personal skills have different names and none was chosen; they were still in the prompt.
- One run per cell, one project, Rails and Flutter only: no Phoenix, Go or Rails-with-real-generator task, and no false-negative search.
- Over-selection is a judgment: Codex added `ui-design` and `accessibility` to task 3, and both agents added `api-design` or `data-migrations` to task 1.
