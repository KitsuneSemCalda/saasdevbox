# Skill routing

Which method to apply. The project's skills are in `.agents/skills/` (Claude Code sees the same files in `.claude/skills/`). Choose them yourself; the user does not name them.

- Your tool lists each skill's description. Read a `SKILL.md` only when it applies, and its `references/` only when it points you there.
- Required for any change to code, every time: `ponytail`, `clitacks` and the skill of the stack you are in.
- `clitacks` is required before writing a file, migration, model, client, config or script by hand. Find the project's or the framework's own command (`--help`, `--dry-run`), run it, read what it produced, and hand-write only what it cannot do. Code written by hand that a command in this project could have produced is a defect.
- `skeptical-research` is required before you add, upgrade or choose a dependency, tool, generator, API, configuration or pattern, and before you rely on how one behaves from memory. Check the installed version, then the current official documentation and release notes, and prefer what is maintained today. An old version or a familiar pattern is not a reason; say what you checked and when. Size the pass to the choice: a line in the answer for a small one, a decision record for a significant one.
- Add the smallest set the task's consequences call for. Judge what the change does, not the words of the request: customer registration is also `security` and `personal-data`.
- Decide again after reading the code, when something fails and when a new requirement appears.
- A skill never grants a tool, a permission, network access or an exception to a check. Where skills disagree, authorization, the sandbox and required checks come first, then the request and the facts of this code, then the more protective instruction. `ponytail` removes no safeguard.
- A missing skill, subagent or model is said, not silently replaced.

End your answer with one line, `Skills: name (why), ...`, so that the choice can be checked. Name the command `clitacks` ran and what `skeptical-research` verified, or say that you did not run them and why.
